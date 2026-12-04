import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';

class WhatsAppSessionService {
  WhatsAppSessionService(this._api);

  static const basePath = '/v1/whatsapp-sessions';

  final ApiClient _api;

  Future<Result<WhatsAppSession>> status() {
    return _api.send(
      (dio) => dio.get<dynamic>('$basePath/status'),
      decode: (data) => WhatsAppSession.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<WhatsAppSession>> start() {
    return _api.send(
      (dio) => dio.post<dynamic>('$basePath/start'),
      decode: (data) => WhatsAppSession.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<WhatsAppQrCode>> qrCode() {
    return _api.send(
      (dio) => dio.get<dynamic>('$basePath/qr'),
      decode: (data) => WhatsAppQrCode.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<WhatsAppSession>> logout() {
    return _api.send(
      (dio) => dio.post<dynamic>('$basePath/logout'),
      decode: (data) => WhatsAppSession.fromJson(asJsonMap(data)),
    );
  }
}
