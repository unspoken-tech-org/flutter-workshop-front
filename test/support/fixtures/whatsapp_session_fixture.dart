import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';

/// PNG 1x1 transparente válido, para os testes não dependerem de assets.
const tinyPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
    'z8BQDwAFgwJ/lK3Q6wAAAABJRU5ErkJggg==';

/// QR Code sintético e legível (conteúdo fictício
/// `https://example.com/pareamento-whatsapp-demo`), para as capturas visuais.
const syntheticQrPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAASgAAAEoCAMAAADc2ZwrAAAABlBMVEX///8AAABV'
    'wtN+AAAC/0lEQVR42u3SSY4iMBAEwOb/n+57S6gyy2bRTOQNsGsJ8/MjIiIiIiIi'
    'IiLywTyW+Xs/rbft/+ze7X1AgQIFChQoUKBaqPHgAJM+xLb+KeDx/qBAgQIFChQo'
    'UMvBtjCnQC347X1AgQIFChQoUKBeVfj2+Rb+9nygQIECBQoUKFDvgkobTjDT99s5'
    'QIECBQoUKFCg3gX16vPp/Qn2tD4oUKBAgQIFCtQtqDbpoJ/6vN0HFChQoEB90WdQ'
    'oL4c6jRTo3SQ9CG29T8eUKBAgfrmgAIF6sqi08DPfp/qtVBTvxY2vQ8KFChQoECB'
    'AtVCncKk56cF0v7pvS0sKFCgQIECBQpUC9U2Sn9PFxwHXj5wuw8oUKBAgQIFClTb'
    '+PT3doGpT9s3rVMDgQIFChQoUKBAlQ1TkPT+do4JfrtXPS8oUKBAgQIFCtRQuC14'
    'a5Ftn/bc6YOCAgUKFChQoEA9wkwA7QIt0BbutD4oUKBAgQIFClQL1S7cLpAuloJu'
    'HxgUKFCgQIECBWoLtV1sOp8CpAtPC27nAgUKFChQoECBOoVKgW4BtwtMgFPd9HtQ'
    'oECBAgUKFKhbUNuBtudvP8R1IFCgQIECBQoUqBKqBU1B0oGne219UKBAgQIFChSo'
    '21DTgtvG0/32obaw14BAgQIFChQoUP89VAoyAaX3TsHTedKHiuFAgQIFChQoUKDC'
    'bBdvG6f3pwe9/WCgQIECBQoUKFDtwNvPLfh2gXaOFA4UKFCgQIECBaqFahs9S3r+'
    'Fnw7X/sgoECBAgUKFChQr86zRtMgLWRbfzr3NiBQoECBAgUK1D8L9VgmhdoONvVL'
    '57n2zwEFChQoUKBAgRoWas9PUOnCpw+4/SOAAgUKFChQoEDdgkoX3MKndV8FCQoU'
    'KFCgQIEC9S1Q7YDpPOuFDh8MFChQoECBAgXq3VBpvRaqhTl9KFCgQIECBQoUqC3U'
    '7fPpQtOi2/vTvPE+oECBAgUKFChQlxun36e/T0Dp5/YcKFCgQIECBQqUiIiIiIiI'
    'iIjIF+UXG0GKQc/0hLQAAAAASUVORK5CYII=';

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
