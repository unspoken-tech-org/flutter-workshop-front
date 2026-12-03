import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';

import '../fixtures/whatsapp_session_fixture.dart';

/// Fake tipado de [WhatsAppSessionRepository].
///
/// Leituras devolvem [statusResult] por padrão; as ações de conexão precisam
/// de [onStart], [onQrCode] ou [onLogout] configurados para o teste afirmar o
/// chamado e controlar a transição de estado.
class FakeWhatsAppSessionRepository extends Fake
    implements WhatsAppSessionRepository {
  FakeWhatsAppSessionRepository({
    Result<WhatsAppSession>? statusResult,
    this.onStatus,
    this.onStart,
    this.onQrCode,
    this.onLogout,
  }) : statusResult = statusResult ?? Ok(buildWhatsAppSession());

  Result<WhatsAppSession> statusResult;
  Future<Result<WhatsAppSession>> Function()? onStatus;
  Future<Result<WhatsAppSession>> Function()? onStart;
  Future<Result<WhatsAppQrCode>> Function()? onQrCode;
  Future<Result<WhatsAppSession>> Function()? onLogout;

  int statusCalls = 0;
  int startCalls = 0;
  int qrCodeCalls = 0;
  int logoutCalls = 0;

  @override
  Future<Result<WhatsAppSession>> status() async {
    statusCalls++;
    if (onStatus != null) return onStatus!();
    return statusResult;
  }

  @override
  Future<Result<WhatsAppSession>> start() async {
    startCalls++;
    if (onStart != null) return onStart!();
    return Ok(
      buildWhatsAppSession(
        connected: false,
        status: WhatsAppSession.statusScanQrCode,
      ),
    );
  }

  @override
  Future<Result<WhatsAppQrCode>> qrCode() async {
    qrCodeCalls++;
    if (onQrCode != null) return onQrCode!();
    return Ok(buildWhatsAppQrCode());
  }

  @override
  Future<Result<WhatsAppSession>> logout() async {
    logoutCalls++;
    if (onLogout != null) return onLogout!();
    return Ok(
      buildWhatsAppSession(
        connected: false,
        status: WhatsAppSession.statusStopped,
        phone: null,
      ),
    );
  }
}
