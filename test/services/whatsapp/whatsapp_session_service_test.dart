import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/services/whatsapp/whatsapp_session_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

Map<String, dynamic> _statusJson({
  bool enabled = true,
  bool connected = true,
  String status = 'WORKING',
}) => {
  'enabled': enabled,
  'provider': 'waha',
  'connected': connected,
  'status': status,
  'session': 'default',
  'phone': connected ? '5511987654321' : null,
};

ResponseBody _jsonResponse(Object? data, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('WhatsAppSessionService', () {
    test('status lê GET /v1/whatsapp-sessions/status', () async {
      final adapter = StubHttpClientAdapter(
        (_) async => _jsonResponse(_statusJson()),
      );
      final service = WhatsAppSessionService(ApiClient(testDio(adapter)));

      final result = await service.status();

      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.path, '/v1/whatsapp-sessions/status');
      final session = (result as Ok<WhatsAppSession>).value;
      expect(session.connected, isTrue);
      expect(session.phone, '5511987654321');
    });

    test('start chama POST /v1/whatsapp-sessions/start', () async {
      final adapter = StubHttpClientAdapter(
        (_) async =>
            _jsonResponse(_statusJson(connected: false, status: 'STARTING')),
      );
      final service = WhatsAppSessionService(ApiClient(testDio(adapter)));

      final result = await service.start();

      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.path, '/v1/whatsapp-sessions/start');
      final session = (result as Ok<WhatsAppSession>).value;
      expect(session.status, 'STARTING');
      expect(session.connected, isFalse);
    });

    test(
      'qrCode lê GET /v1/whatsapp-sessions/qr e decodifica a imagem',
      () async {
        final adapter = StubHttpClientAdapter(
          (_) async => _jsonResponse({
            'status': 'SCAN_QR_CODE',
            'qrCodeBase64': 'aVZCT1J3MEtHZ28=',
            'mimeType': 'image/png',
          }),
        );
        final service = WhatsAppSessionService(ApiClient(testDio(adapter)));

        final result = await service.qrCode();

        expect(adapter.requests.single.method, 'GET');
        expect(adapter.requests.single.path, '/v1/whatsapp-sessions/qr');
        final qrCode = (result as Ok<WhatsAppQrCode>).value;
        expect(qrCode.status, 'SCAN_QR_CODE');
        expect(qrCode.mimeType, 'image/png');
        expect(qrCode.hasImage, isTrue);
      },
    );

    test('logout chama POST /v1/whatsapp-sessions/logout', () async {
      final adapter = StubHttpClientAdapter(
        (_) async =>
            _jsonResponse(_statusJson(connected: false, status: 'STOPPED')),
      );
      final service = WhatsAppSessionService(ApiClient(testDio(adapter)));

      final result = await service.logout();

      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.path, '/v1/whatsapp-sessions/logout');
      expect((result as Ok<WhatsAppSession>).value.status, 'STOPPED');
    });

    test('devolve Err quando a API falha', () async {
      final adapter = StubHttpClientAdapter.json(status: 500, data: {});
      final service = WhatsAppSessionService(ApiClient(testDio(adapter)));

      final result = await service.status();

      expect(result, isA<Err<WhatsAppSession>>());
      expect((result as Err<WhatsAppSession>).failure, isA<ServerFailure>());
    });
  });
}
