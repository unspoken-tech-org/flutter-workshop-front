import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/label_scan/label_scan_result.dart';

/// `POST /v1/label-scans` e `PUT /v1/label-scans/{scanId}/sample`.
///
/// Os bytes da foto vão direto da memória para o multipart; nunca são
/// gravados em disco nem logados. As falhas não viram aviso global
/// (`silent`): o fluxo da leitura mostra o próprio diálogo.
class LabelScanService {
  LabelScanService(this._api);

  final ApiClient _api;

  static const _base = '/v1/label-scans';

  static MultipartFile _image(Uint8List bytes, String mediaType) =>
      MultipartFile.fromBytes(
        bytes,
        filename: mediaType == 'image/webp' ? 'label.webp' : 'label.jpg',
        contentType: DioMediaType.parse(mediaType),
      );

  static Options get _silent => Options(extra: {'silent': true});

  /// Somente E2E (Patrol Android): fixture do `FakeLabelExtractor` da API
  /// enviada no header `X-Workshop-Label-Fixture` (`FULL`, `BLURRY`, `EMPTY`,
  /// `PARTIAL`, `LOW_CONFIDENCE`). A compressão real descarta o comentário
  /// JPEG que carregaria a fixture; o teste roda no mesmo isolate e troca o
  /// valor sem reiniciar a API. Ignorado em release.
  static String? e2eLabelFixtureOverride;

  static Options get _scanOptions {
    final fixture = kReleaseMode ? null : e2eLabelFixtureOverride;
    return Options(
      extra: {'silent': true},
      headers: {'X-Workshop-Label-Fixture': ?fixture},
    );
  }

  Future<Result<LabelScanResult>> scan({
    required int customerId,
    required Uint8List bytes,
    required String mediaType,
  }) {
    return _api.send(
      (dio) => dio.post<dynamic>(
        _base,
        data: FormData.fromMap({
          'customerId': customerId.toString(),
          'image': _image(bytes, mediaType),
        }),
        options: _scanOptions,
      ),
      expectedStatus: {201, 200},
      decode: (data) => LabelScanResult.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<LabelScanSampleSaved>> saveSample({
    required String scanId,
    required Uint8List bytes,
    required String mediaType,
  }) {
    return _api.send(
      (dio) => dio.put<dynamic>(
        '$_base/${Uri.encodeComponent(scanId)}/sample',
        data: FormData.fromMap({'image': _image(bytes, mediaType)}),
        options: _silent,
      ),
      decode: (data) => LabelScanSampleSaved.fromJson(asJsonMap(data)),
    );
  }
}
