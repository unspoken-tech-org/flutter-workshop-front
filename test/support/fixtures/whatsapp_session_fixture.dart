import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';

/// PNG 1x1 transparente válido, para os testes não dependerem de assets.
const tinyPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
    'z8BQDwAFgwJ/lK3Q6wAAAABJRU5ErkJggg==';

WhatsAppSession buildWhatsAppSession({
  bool enabled = true,
  String provider = 'waha',
  bool? connected,
  String? status,
  String session = 'default',
  String? phone = '5511987654321',
}) {
  final effectiveStatus =
      status ?? (connected == false ? 'STOPPED' : 'WORKING');
  return WhatsAppSession(
    enabled: enabled,
    provider: provider,
    connected: connected ?? effectiveStatus == WhatsAppSession.statusWorking,
    status: effectiveStatus,
    session: session,
    phone: phone,
  );
}

WhatsAppQrCode buildWhatsAppQrCode({
  String status = WhatsAppSession.statusScanQrCode,
  String? qrCodeBase64 = tinyPngBase64,
  String? mimeType = 'image/png',
}) {
  return WhatsAppQrCode(
    status: status,
    qrCodeBase64: qrCodeBase64,
    mimeType: mimeType,
  );
}
