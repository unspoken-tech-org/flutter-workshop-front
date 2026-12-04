import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/services/whatsapp/whatsapp_session_service.dart';

/// Repositório da conexão do WhatsApp exibida em Configurações → Mensagens.
class WhatsAppSessionRepository {
  WhatsAppSessionRepository({
    required WhatsAppSessionService whatsAppSessionService,
  }) : _service = whatsAppSessionService;

  final WhatsAppSessionService _service;

  Future<Result<WhatsAppSession>> status() => _service.status();

  Future<Result<WhatsAppSession>> start() => _service.start();

  Future<Result<WhatsAppQrCode>> qrCode() => _service.qrCode();

  Future<Result<WhatsAppSession>> logout() => _service.logout();
}
