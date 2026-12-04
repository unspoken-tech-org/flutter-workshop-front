import 'dart:convert';
import 'dart:typed_data';

/// QR Code de pareamento (`GET /v1/whatsapp-sessions/qr`).
///
/// A API devolve o PNG em base64 apenas enquanto a sessão está em
/// `SCAN_QR_CODE`; nos outros estados [qrCodeBase64] vem nulo.
class WhatsAppQrCode {
  const WhatsAppQrCode({
    required this.status,
    this.qrCodeBase64,
    this.mimeType,
  });

  factory WhatsAppQrCode.fromJson(Map<String, dynamic> json) {
    return WhatsAppQrCode(
      status: json['status'] as String? ?? '',
      qrCodeBase64: json['qrCodeBase64'] as String?,
      mimeType: json['mimeType'] as String?,
    );
  }

  final String status;
  final String? qrCodeBase64;
  final String? mimeType;

  bool get hasImage => imageBytes != null;

  /// PNG decodificado, pronto para `Image.memory`; nulo se o conteúdo não for
  /// um base64 válido.
  Uint8List? get imageBytes {
    final encoded = qrCodeBase64;
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      return null;
    }
  }
}
