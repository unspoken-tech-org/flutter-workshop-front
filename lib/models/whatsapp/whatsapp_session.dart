import 'package:flutter_workshop_front/core/format/br_format.dart';

/// Estado da sessão de WhatsApp usada pelos envios automáticos
/// (`GET /v1/whatsapp-sessions/status`).
///
/// [status] preserva o valor bruto do provedor (`WORKING`, `SCAN_QR_CODE`,
/// `STARTING`, `STOPPED`, `FAILED`, ...) e os estados da própria API
/// (`DISABLED`, `UNAVAILABLE`), para que estados novos não quebrem a tela.
class WhatsAppSession {
  const WhatsAppSession({
    required this.enabled,
    required this.provider,
    required this.connected,
    required this.status,
    required this.session,
    this.phone,
  });

  factory WhatsAppSession.fromJson(Map<String, dynamic> json) {
    return WhatsAppSession(
      enabled: json['enabled'] as bool? ?? false,
      provider: json['provider'] as String? ?? 'noop',
      connected: json['connected'] as bool? ?? false,
      status: json['status'] as String? ?? statusUnknown,
      session: json['session'] as String? ?? '',
      phone: json['phone'] as String?,
    );
  }

  static const statusDisabled = 'DISABLED';
  static const statusUnavailable = 'UNAVAILABLE';
  static const statusUnknown = 'UNKNOWN';
  static const statusWorking = 'WORKING';
  static const statusScanQrCode = 'SCAN_QR_CODE';
  static const statusStarting = 'STARTING';
  static const statusStopped = 'STOPPED';
  static const statusFailed = 'FAILED';

  final bool enabled;
  final String provider;
  final bool connected;
  final String status;
  final String session;
  final String? phone;

  bool get isDisabled =>
      !enabled || provider.toLowerCase() == 'noop' || status == statusDisabled;

  bool get isUnavailable => status == statusUnavailable;

  bool get isWaitingForQrCode => status == statusScanQrCode;

  bool get isStarting => status == statusStarting;

  bool get isStopped => status == statusStopped;

  bool get isFailed => status == statusFailed;

  /// Sessão que deixou de estar conectada (`FAILED`/`STOPPED`): as mensagens
  /// automáticas estão paradas e o usuário precisa reconectar.
  bool get isSessionDown =>
      !connected && !isDisabled && !isUnavailable && (isFailed || isStopped);

  /// Rótulo em português para o status atual da conexão.
  String get statusLabel => switch (status) {
    statusWorking => 'Conectado',
    statusScanQrCode => 'Aguardando QR Code',
    statusStarting => 'Conectando...',
    statusStopped => 'Desconectado',
    statusFailed => 'Falha na conexão',
    statusUnavailable => 'Serviço indisponível',
    statusDisabled => 'Desabilitado no ambiente',
    _ => 'Desconhecido',
  };

  /// Número no formato `(11) 98765-4321`, quando a API informa o telefone.
  String? get formattedPhone {
    final digits = BrFormat.digitsOnly(phone);
    if (digits.isEmpty) return null;
    final national = digits.length > 11 && digits.startsWith('55')
        ? digits.substring(2)
        : digits;
    return BrFormat.phone(national);
  }
}
