import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/label_scan/label_scan_result.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/repositories/label_scan/label_scan_repository.dart';
import 'package:flutter_workshop_front/services/label_scan/label_scan_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

const scanId = '6f1c0000-0000-4000-8000-000000000001';

Map<String, Object?> fullScan() => {
  'scanId': scanId,
  'qualityIssue': null,
  'sampleOptInAvailable': false,
  'extracted': {
    'brand': {'value': 'Electrolux', 'confidence': 0.98},
    'model': {'value': 'ERG22', 'confidence': 0.6},
    'labelType': {'value': null, 'confidence': 0.0},
    'serialNumber': {'value': '32201158', 'confidence': 0.95},
    'voltage': {'value': 'V127', 'confidence': 0.9},
  },
  'suggestion': {
    'type': {'value': 'aspirador vertical', 'typeId': 12},
    'brand': {'value': 'electrolux', 'brandId': 345},
    'model': {'value': null, 'modelId': null},
    'serialNumber': '32201158',
    'voltage': 'V127',
  },
  'existingDevice': {
    'match': 'MODEL_WITHOUT_SERIAL',
    'candidates': [
      {
        'id': 6421,
        'code': 'AP-6421',
        'typeName': 'aspirador vertical',
        'brandName': 'electrolux',
        'modelName': 'erg22',
        'colors': [
          {'id': 1, 'name': 'preto'},
        ],
        'voltage': null,
        'disposed': false,
        'hasOpenOrder': true,
        'openOrderId': 1234,
      },
    ],
  },
  'serialOnOtherCustomer': true,
};

void main() {
  final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 1, 2, 3]);

  Future<Result<LabelScanResult>> scanWith(StubHttpClientAdapter adapter) =>
      LabelScanService(
        ApiClient(testDio(adapter)),
      ).scan(customerId: 15, bytes: bytes, mediaType: 'image/jpeg');

  test(
    'POST /v1/label-scans envia multipart e decodifica a resposta',
    () async {
      final adapter = StubHttpClientAdapter.json(status: 201, data: fullScan());
      final res = await scanWith(adapter);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/v1/label-scans');
      expect(request.extra['silent'], true);
      final form = request.data as FormData;
      expect(Map.fromEntries(form.fields), {'customerId': '15'});
      expect(form.files.single.key, 'image');
      expect(form.files.single.value.contentType.toString(), 'image/jpeg');

      final result = (res as Ok<LabelScanResult>).value;
      expect(result.scanId, scanId);
      expect(result.isUnusable, isFalse);
      expect(result.suggestion.type.matched, isTrue);
      expect(result.suggestion.model.matched, isFalse);
      expect(result.suggestion.voltage, DeviceVoltage.v127);
      expect(result.extracted.model.isLowConfidence, isTrue);
      expect(result.extracted.brand.isLowConfidence, isFalse);
      expect(
        result.existingDevice.match,
        ExistingDeviceMatchType.modelWithoutSerial,
      );
      final candidate = result.existingDevice.candidates.single;
      expect(candidate.isBlocked, isTrue);
      expect(candidate.openOrderId, 1234);
      expect(candidate.colors, ['preto']);
      expect(result.serialOnOtherCustomer, isTrue);
    },
  );

  test('qualityIssue e extração vazia tornam a leitura inutilizável', () {
    final blurry = LabelScanResult.fromJson({
      'scanId': scanId,
      'qualityIssue': 'BLURRY',
      'sampleOptInAvailable': true,
    });
    expect(blurry.qualityIssue, LabelScanQualityIssue.blurry);
    expect(blurry.isUnusable, isTrue);
    expect(LabelScanResult.fromJson({'scanId': scanId}).isUnusable, isTrue);
  });

  Future<LabelScanError> errorFor(
    int status,
    String code, {
    Map<String, List<String>> headers = const {},
  }) async {
    final res = await scanWith(
      StubHttpClientAdapter.json(
        status: status,
        headers: headers,
        data: {
          'error': {'code': code, 'message': 'x'},
        },
      ),
    );
    return LabelScanError.from((res as Err).failure);
  }

  test('503 permite retry; 429 não', () async {
    expect(
      (await errorFor(503, 'label-extraction.unavailable')).canRetry,
      isTrue,
    );
    expect(
      (await errorFor(429, 'label-scan.daily-limit-reached')).canRetry,
      isFalse,
    );
  });

  test('415 vira foto inválida com retry', () async {
    final error = await errorFor(415, 'label-scan.unsupported-media');
    expect(error.kind, LabelScanErrorKind.invalidPhoto);
    expect(error.canRetry, isTrue);
  });

  test('413 e 400 viram foto inválida', () async {
    expect(
      (await errorFor(413, 'payload.too.large')).kind,
      LabelScanErrorKind.invalidPhoto,
    );
    expect(
      (await errorFor(400, 'erro.validacao')).kind,
      LabelScanErrorKind.invalidPhoto,
    );
  });

  test('429 vira limite diário considerando Retry-After, sem retry', () async {
    final error = await errorFor(
      429,
      'label-scan.daily-limit-reached',
      headers: {
        'retry-after': ['7200'],
      },
    );
    expect(error.kind, LabelScanErrorKind.dailyLimit);
    expect(error.canRetry, isFalse);
    expect(error.message, contains('2 h'));
  });

  test('503 vira indisponível, com retry da mesma foto', () async {
    final error = await errorFor(503, 'label-extraction.unavailable');
    expect(error.kind, LabelScanErrorKind.unavailable);
    expect(error.canRetry, isTrue);
  });

  test('rede vira erro com retry', () {
    final error = LabelScanError.from(const NetworkFailure());
    expect(error.kind, LabelScanErrorKind.network);
    expect(error.canRetry, isTrue);
  });

  test('PUT sample envia multipart e decodifica savedAt', () async {
    final adapter = StubHttpClientAdapter.json(
      data: {'scanId': scanId, 'savedAt': '2026-12-18T10:00:00Z'},
    );
    final res = await LabelScanService(
      ApiClient(testDio(adapter)),
    ).saveSample(scanId: scanId, bytes: bytes, mediaType: 'image/jpeg');
    expect(adapter.requests.single.method, 'PUT');
    expect(adapter.requests.single.path, '/v1/label-scans/$scanId/sample');
    expect((res as Ok<LabelScanSampleSaved>).value.savedAt, isNotNull);
  });

  test('erros do sample têm mensagens amigáveis (409/502)', () {
    expect(
      labelSampleErrorMessage(
        const ConflictFailure(
          message: 'x',
          code: 'label-scan.sample-not-eligible',
          statusCode: 409,
        ),
      ),
      contains('não pode mais'),
    );
    expect(
      labelSampleErrorMessage(const ServerFailure(statusCode: 502)),
      contains('mais tarde'),
    );
  });

  test('labelScanId vai na raiz da OS e no PATCH', () {
    final order = const CreateServiceOrderInput(
      customerDeviceId: 1,
      problem: 'p',
      labelScanId: scanId,
    ).toJson();
    expect(order['labelScanId'], scanId);
    expect(
      const CreateServiceOrderInput(
        customerDeviceId: 1,
        problem: 'p',
      ).toJson().containsKey('labelScanId'),
      isFalse,
    );
    final patch = const UpdateCustomerDeviceInput(
      serialNumber: '1',
      labelScanId: scanId,
    ).toJson();
    expect(patch, {'serialNumber': '1', 'labelScanId': scanId});
  });

  test(
    'o header de fixture E2E só vai quando o override está ligado',
    () async {
      addTearDown(() => LabelScanService.e2eLabelFixtureOverride = null);
      final plain = StubHttpClientAdapter.json(status: 201, data: fullScan());
      await scanWith(plain);
      expect(
        plain.requests.single.headers.containsKey('X-Workshop-Label-Fixture'),
        isFalse,
      );

      LabelScanService.e2eLabelFixtureOverride = 'BLURRY';
      final forced = StubHttpClientAdapter.json(status: 201, data: fullScan());
      await scanWith(forced);
      expect(
        forced.requests.single.headers['X-Workshop-Label-Fixture'],
        'BLURRY',
      );
    },
  );
}
