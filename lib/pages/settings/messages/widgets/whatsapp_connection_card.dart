import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/settings/messages/whatsapp_connection_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/whatsapp_qr_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';

/// Card "Conexão do WhatsApp" no topo de Configurações → Mensagens.
class WhatsAppConnectionCard extends StatelessWidget {
  const WhatsAppConnectionCard({super.key, required this.controller});

  final WhatsAppConnectionController controller;

  Future<void> _connect(BuildContext context) async {
    final started = await controller.connect();
    if (!started || !context.mounted) return;
    // A API já reinicia sessões em FAILED/STOPPED: quando ela volta conectada
    // não há QR Code para mostrar.
    if (controller.isConnected) return;
    await WhatsAppQrDialog.show(context, controller);
    if (context.mounted) unawaited(controller.refresh());
  }

  Future<void> _disconnect(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => WsDialog(
        title: 'Desconectar o WhatsApp?',
        subtitle: 'As mensagens automáticas deixam de ser enviadas.',
        icon: Icons.link_off,
        tone: WsDialogTone.danger,
        semanticsPrefix: 'settings.messages.whatsapp.disconnectDialog',
        body: const Text(
          'O número será desconectado e será preciso escanear um novo QR '
          'Code para voltar a enviar mensagens automáticas.',
          style: TextStyle(fontSize: 13),
        ),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          semanticsIdentifier:
              'settings.messages.whatsapp.disconnectDialog.cancel',
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        primaryAction: WsDialogAction(
          label: 'Desconectar',
          icon: Icons.link_off,
          semanticsIdentifier:
              'settings.messages.whatsapp.disconnectDialog.confirm',
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
        onClose: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    if (confirmed == true) await controller.disconnect();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final session = controller.session;
        return WsCard(
          semanticsIdentifier: 'settings.messages.whatsapp.card',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.lg,
            children: [
              _ConnectionHeader(session: session, controller: controller),
              if (session?.isSessionDown ?? false)
                _SessionDownNotice(session: session!),
              _ConnectionDescription(session: session, controller: controller),
              _ConnectionActions(
                controller: controller,
                onConnect: () => unawaited(_connect(context)),
                onDisconnect: () => unawaited(_disconnect(context)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ConnectionHeader extends StatelessWidget {
  const _ConnectionHeader({required this.session, required this.controller});

  final WhatsAppSession? session;
  final WhatsAppConnectionController controller;

  @override
  Widget build(BuildContext context) {
    final connected = session?.connected ?? false;
    final phone = session?.formattedPhone;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.md,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: connected ? WsColors.successTint : WsColors.primaryTint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.chat_bubble_outline,
            size: 20,
            color: connected ? WsColors.successText : WsColors.primary,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.xs,
            children: [
              Wrap(
                spacing: WsSpacing.sm,
                runSpacing: WsSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Conexão do WhatsApp',
                    style: WsTextStyles.cardTitle.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                  Semantics(
                    identifier: 'settings.messages.whatsapp.status',
                    child: _StatusPill(session: session),
                  ),
                  if (phone != null)
                    Text(
                      'Número conectado: $phone',
                      style: WsTextStyles.bodySmall.copyWith(
                        color: WsColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              Text(
                'Este é o número usado nos envios automáticos de Nova OS e '
                'Aparelho pronto.',
                style: WsTextStyles.bodySmall.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Semantics(
          identifier: 'settings.messages.whatsapp.refresh',
          button: true,
          child: IconButton(
            tooltip: 'Atualizar status',
            onPressed: controller.isRefreshing
                ? null
                : () => unawaited(controller.refresh()),
            icon: controller.isRefreshing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh, size: 20),
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.session});

  final WhatsAppSession? session;

  @override
  Widget build(BuildContext context) {
    final (background, border, foreground) = _colors(session);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 10),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        session?.statusLabel ?? 'Verificando...',
        style: WsTextStyles.badge.copyWith(color: foreground),
      ),
    );
  }

  static (Color, Color, Color) _colors(WhatsAppSession? session) {
    if (session == null) {
      return (WsColors.surfaceSubtle, WsColors.border, WsColors.textSecondary);
    }
    if (session.connected) {
      return (
        WsColors.successTint,
        WsColors.warrantyBorder,
        WsColors.successText,
      );
    }
    if (session.isDisabled) {
      return (WsColors.surfaceSubtle, WsColors.border, WsColors.textMuted);
    }
    if (session.isUnavailable || session.isFailed) {
      return (WsColors.dangerTint, WsColors.dangerBorder, WsColors.dangerText);
    }
    if (session.isWaitingForQrCode || session.isStarting) {
      return (
        WsColors.warningTint,
        WsColors.warningBorder,
        WsColors.warningText,
      );
    }
    return (WsColors.surfaceSubtle, WsColors.border, WsColors.textSecondary);
  }
}

/// Aviso em destaque quando a sessão deixa de estar conectada
/// (`FAILED`/`STOPPED`).
///
/// Reaproveita o tom de alerta dos demais avisos do produto; a ação de
/// reconectar continua nos botões do rodapé do card.
class _SessionDownNotice extends StatelessWidget {
  const _SessionDownNotice({required this.session});

  final WhatsAppSession session;

  @override
  Widget build(BuildContext context) {
    final failed = session.isFailed;
    return Semantics(
      identifier: 'settings.messages.whatsapp.sessionDown',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(WsSpacing.md),
        decoration: BoxDecoration(
          color: WsColors.warningTint,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: WsColors.warningBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            Icon(
              failed ? Icons.error_outline : Icons.link_off,
              size: 18,
              color: WsColors.warningText,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.xs,
                children: [
                  Text(
                    failed
                        ? 'Sessão do WhatsApp caiu'
                        : 'Sessão do WhatsApp desconectada',
                    style: WsTextStyles.bodySmall.copyWith(
                      color: WsColors.warningText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    failed
                        ? 'A conexão falhou e as mensagens automáticas estão '
                              'paradas. Reconecte para voltar a enviar.'
                        : 'As mensagens automáticas estão paradas. Reconecte '
                              'para voltar a enviar.',
                    style: WsTextStyles.bodySmall.copyWith(
                      color: WsColors.warningText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionDescription extends StatelessWidget {
  const _ConnectionDescription({
    required this.session,
    required this.controller,
  });

  final WhatsAppSession? session;
  final WhatsAppConnectionController controller;

  @override
  Widget build(BuildContext context) {
    final text = _description();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.sm,
      children: [
        Text(
          text,
          style: WsTextStyles.bodySmall.copyWith(color: WsColors.textSecondary),
        ),
        if (!controller.canEnableTemplates)
          Text(
            'Os toggles de envio automático dependem desta conexão.',
            style: WsTextStyles.caption.copyWith(color: WsColors.warningText),
          ),
      ],
    );
  }

  String _description() {
    final current = session;
    if (current == null) {
      return controller.hasLoadError
          ? 'Não foi possível consultar a conexão do WhatsApp. Atualize o '
                'status e tente novamente.'
          : 'Consultando a conexão do WhatsApp...';
    }
    if (current.isDisabled) {
      return 'O envio automático de WhatsApp está desabilitado neste '
          'ambiente. Nenhuma mensagem automática será enviada.';
    }
    if (current.isUnavailable) {
      return 'Não foi possível falar com o serviço de WhatsApp. Verifique o '
          'servidor e atualize o status.';
    }
    if (current.connected) {
      return 'O número está conectado e pronto para enviar as mensagens '
          'automáticas.';
    }
    if (current.isWaitingForQrCode) {
      return 'Escaneie o QR Code com o celular da oficina para concluir a '
          'conexão.';
    }
    if (current.isStarting) {
      return 'A sessão está iniciando. O QR Code aparece em instantes.';
    }
    if (current.isFailed) {
      return 'A conexão com o WhatsApp caiu. Reconecte para voltar a enviar '
          'as mensagens automáticas.';
    }
    if (current.isStopped) {
      return 'A sessão do WhatsApp está desconectada. Reconecte para voltar a '
          'enviar as mensagens automáticas.';
    }
    return 'Conecte o número que enviará as mensagens automáticas aos '
        'clientes.';
  }
}

class _ConnectionActions extends StatelessWidget {
  const _ConnectionActions({
    required this.controller,
    required this.onConnect,
    required this.onDisconnect,
  });

  final WhatsAppConnectionController controller;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final connected = controller.isConnected;
    final disabled = controller.isDisabled;
    final sessionDown = controller.isSessionDown;

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: WsSpacing.md,
      runSpacing: WsSpacing.sm,
      children: [
        if (connected)
          Semantics(
            identifier: 'settings.messages.whatsapp.disconnect',
            button: true,
            child: OutlinedButton.icon(
              onPressed: controller.isDisconnecting ? null : onDisconnect,
              style: OutlinedButton.styleFrom(
                foregroundColor: WsColors.dangerText,
                side: const BorderSide(color: WsColors.dangerBorder),
              ),
              icon: controller.isDisconnecting
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.link_off, size: 18),
              label: Text(
                controller.isDisconnecting ? 'Desconectando...' : 'Desconectar',
              ),
            ),
          )
        else
          Semantics(
            identifier: 'settings.messages.whatsapp.connect',
            button: true,
            child: FilledButton.icon(
              onPressed: disabled || controller.isStarting ? null : onConnect,
              icon: controller.isStarting
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WsColors.onPrimary,
                      ),
                    )
                  : Icon(
                      sessionDown ? Icons.refresh : Icons.qr_code_2,
                      size: 18,
                    ),
              label: Text(
                controller.isStarting
                    ? 'Conectando...'
                    : sessionDown
                    ? 'Reconectar WhatsApp'
                    : 'Conectar WhatsApp',
              ),
            ),
          ),
      ],
    );
  }
}
