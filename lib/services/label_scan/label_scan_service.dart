import 'dart:typed_data';

import 'package:dio/dio.dart';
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
        options: _silent,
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
