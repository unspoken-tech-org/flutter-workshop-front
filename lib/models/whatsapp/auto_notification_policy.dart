import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';

/// Motivo que impede o envio automático por WhatsApp em um fluxo (Nova OS ou
/// transição para `PRONTO`).
enum AutoNotificationBlocker {
  templateDisabled,
  whatsAppSessionDown,
  whatsAppDisconnected,
}

extension AutoNotificationBlockerMessage on AutoNotificationBlocker {
  /// Aviso curto exibido junto ao checkbox bloqueado, orientando onde
  /// habilitar o template ou reconectar o WhatsApp.
  String get message => switch (this) {
    AutoNotificationBlocker.templateDisabled =>
      'Envio automático desabilitado. Ative em Configurações → Mensagens.',
    AutoNotificationBlocker.whatsAppSessionDown =>
      'A sessão do WhatsApp caiu. Reconecte em Configurações → Mensagens.',
    AutoNotificationBlocker.whatsAppDisconnected =>
      'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
  };
}

/// Combina o template do fluxo com a conexão do WhatsApp para decidir se o
/// envio automático pode ser oferecido ao usuário.
///
/// Em dúvida não envia: template ausente (consulta falhou) conta como
/// desabilitado e sessão ausente ou desabilitada conta como desconectada.
/// Sessão em `FAILED`/`STOPPED` pede reconexão em vez do primeiro pareamento.
class AutoNotificationPolicy {
  const AutoNotificationPolicy({
    required this.templateEnabled,
    required this.whatsAppConnected,
    this.sessionDown = false,
  });

  factory AutoNotificationPolicy.from({
    required NotificationTemplate? template,
    required WhatsAppSession? session,
  }) => AutoNotificationPolicy(
    templateEnabled: template?.enabled == true,
    whatsAppConnected:
        session != null && session.connected && !session.isDisabled,
    sessionDown: session?.isSessionDown ?? false,
  );

  final bool templateEnabled;
  final bool whatsAppConnected;

  /// A sessão já existia e caiu (`FAILED`/`STOPPED`), em vez de nunca ter
  /// conectado: o aviso pede para reconectar, não apenas conectar.
  final bool sessionDown;

  /// `true` só com template habilitado e WhatsApp conectado.
  bool get canNotify => templateEnabled && whatsAppConnected;

  /// Motivos, na ordem em que os avisos são exibidos.
  List<AutoNotificationBlocker> get blockers => [
    if (!templateEnabled) AutoNotificationBlocker.templateDisabled,
    if (!whatsAppConnected)
      sessionDown
          ? AutoNotificationBlocker.whatsAppSessionDown
          : AutoNotificationBlocker.whatsAppDisconnected,
  ];

  /// Avisos para o checkbox bloqueado, um por motivo.
  List<String> get messages => [
    for (final blocker in blockers) blocker.message,
  ];
}
