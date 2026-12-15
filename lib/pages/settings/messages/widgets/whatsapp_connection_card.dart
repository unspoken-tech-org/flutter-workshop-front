import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/settings/messages/whatsapp_connection_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/whatsapp_qr_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_icon.dart';
import 'package:material_symbols_icons/symbols.dart';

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
        icon: Symbols.link_off,
        tone: WsDialogTone.danger,
        semanticsPrefix: 'settings.messages.whatsapp.disconnectDialog',
        body: Text(
          'O número será desconectado e será preciso escanear um novo QR '
          'Code para voltar a enviar mensagens automáticas.',
          style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        ),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          semanticsIdentifier:
              'settings.messages.whatsapp.disconnectDialog.cancel',
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        primaryAction: WsDialogAction(
          label: 'Desconectar',
          icon: Symbols.link_off,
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
        final width = MediaQuery.sizeOf(context).width;
        final mobile = width < 800;
        final compactPadding = width < 640;
        final failed = session?.isFailed ?? false;
        return WsCard(
          semanticsIdentifier: 'settings.messages.whatsapp.card',
          padding: EdgeInsets.all(mobile ? 16 : (compactPadding ? 20 : 24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: mobile ? 14 : WsSpacing.lg,
            children: [
              if (failed) const _SessionDownBanner(),
              _ConnectionHeader(session: session, controller: controller),
              _ConnectionFooter(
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
    final mobile = MediaQuery.sizeOf(context).width < 800;

    final title = Text(
      'Conexão do WhatsApp',
      style: WsTextStyles.headlineMd.copyWith(color: WsColors.textPrimary),
    );
    final statusPill = Semantics(
      identifier: 'settings.messages.whatsapp.status',
      child: _StatusPill(session: session),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.md,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: connected ? WsColors.successTint : WsColors.primaryTint,
            borderRadius: BorderRadius.circular(WsRadius.sm),
            border: Border.all(
              color: (connected ? WsColors.success : WsColors.primary)
                  .withValues(alpha: 0.25),
            ),
          ),
          alignment: Alignment.center,
          child: const WhatsAppIcon(size: 22),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.xs,
            children: [
              if (mobile) ...[
                title,
                statusPill,
              ] else
                Wrap(
                  spacing: 10,
                  runSpacing: WsSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [title, statusPill],
                ),
              if (connected && phone != null)
                Text.rich(
                  TextSpan(
                    style: WsTextStyles.bodyMd.copyWith(
                      color: WsColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                    children: [
                      const TextSpan(text: 'Número conectado: '),
                      TextSpan(
                        text: phone,
                        style: WsTextStyles.bodyMd.copyWith(
                          color: WsColors.textPrimary,
                          fontWeight: FontWeight.w500,
                          fontFamily: WsFonts.mono,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              if (connected)
                Text(
                  'Este é o número usado nos envios automáticos de Nova OS e '
                  'Aparelho pronto.',
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textSecondary,
                  ),
                )
              else if (_description(session) case final description?)
                Text(
                  description,
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        if (!mobile) _RefreshButton(controller: controller, size: 36),
      ],
    );
  }

  String? _description(WhatsAppSession? current) {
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
    if (current.isWaitingForQrCode) {
      return 'Escaneie o QR Code com o celular da oficina para concluir a '
          'conexão.';
    }
    if (current.isStarting) {
      return 'A sessão está iniciando. O QR Code aparece em instantes.';
    }
    // FAILED usa o banner de sessão caída no topo do card.
    if (current.isFailed) return null;
    return 'Conecte o número que enviará as mensagens automáticas aos '
        'clientes.';
  }
}

class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.controller, required this.size});

  final WhatsAppConnectionController controller;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'settings.messages.whatsapp.refresh',
      button: true,
      child: IconButton(
        tooltip: 'Atualizar status',
        onPressed: controller.isRefreshing
            ? null
            : () => unawaited(controller.refresh()),
        style: IconButton.styleFrom(
          backgroundColor: WsColors.surface,
          disabledBackgroundColor: WsColors.surface,
          foregroundColor: WsColors.textSecondary,
          disabledForegroundColor: WsColors.textMuted,
          side: const BorderSide(color: WsColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
          fixedSize: Size(size, size),
          minimumSize: Size(size, size),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: controller.isRefreshing
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Symbols.refresh, size: 20),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.session});

  final WhatsAppSession? session;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors(session);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          Flexible(
            child: Text(
              session?.statusLabel ?? 'Verificando...',
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }

  static (Color, Color) _colors(WhatsAppSession? session) {
    if (session == null) {
      return (WsColors.surfaceContainerLow, WsColors.textSecondary);
    }
    if (session.connected) {
      return (WsColors.successTint, WsColors.success);
    }
    if (session.isDisabled) {
      return (WsColors.surfaceContainerLow, WsColors.textSecondary);
    }
    if (session.isUnavailable || session.isFailed) {
      return (WsColors.dangerTint, WsColors.danger);
    }
    if (session.isWaitingForQrCode || session.isStarting) {
      return (WsColors.warningTint, WsColors.warning);
    }
    return (WsColors.surfaceContainerLow, WsColors.textSecondary);
  }
}

/// Faixa de alerta no topo do card quando a sessão deixa de estar conectada
/// (`FAILED`).
class _SessionDownBanner extends StatelessWidget {
  const _SessionDownBanner();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'settings.messages.whatsapp.sessionDown',
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: WsColors.dangerTint,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.danger.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            const Icon(Symbols.error_outline, size: 16, color: WsColors.danger),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    'Sessão do WhatsApp caiu',
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'A conexão falhou e as mensagens automáticas estão '
                    'paradas. Reconecte para voltar a enviar.',
                    style: WsTextStyles.bodySm.copyWith(color: WsColors.danger),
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

class _ConnectionFooter extends StatelessWidget {
  const _ConnectionFooter({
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
    final mobile = MediaQuery.sizeOf(context).width < 800;
    return Container(
      padding: EdgeInsets.only(
        top: connected
            ? (mobile ? 12 : WsSpacing.lg)
            : (mobile ? 8 : WsSpacing.sm),
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: connected
          ? _ConnectedActions(
              controller: controller,
              onDisconnect: onDisconnect,
            )
          : _DisconnectedActions(controller: controller, onConnect: onConnect),
    );
  }
}

class _ConnectedActions extends StatelessWidget {
  const _ConnectedActions({
    required this.controller,
    required this.onDisconnect,
  });

  final WhatsAppConnectionController controller;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 800;
    final description = Text(
      'O número está conectado e pronto para enviar as mensagens automáticas.',
      style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
    );
    final button = Semantics(
      identifier: 'settings.messages.whatsapp.disconnect',
      button: true,
      child: OutlinedButton.icon(
        onPressed: controller.isDisconnecting ? null : onDisconnect,
        style: OutlinedButton.styleFrom(
          foregroundColor: WsColors.danger,
          backgroundColor: WsColors.surface,
          side: BorderSide(color: WsColors.danger.withValues(alpha: 0.3)),
          padding: EdgeInsets.symmetric(
            horizontal: mobile ? 12 : 14,
            vertical: mobile ? 10 : 8,
          ),
          minimumSize: mobile ? const Size(0, 44) : null,
          iconSize: mobile ? 18 : 16,
          textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
        ),
        icon: controller.isDisconnecting
            ? SizedBox.square(
                dimension: mobile ? 18 : 16,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: WsColors.danger,
                ),
              )
            : Icon(Symbols.link_off, size: mobile ? 18 : 16),
        label: Text(
          controller.isDisconnecting ? 'Desconectando...' : 'Desconectar',
        ),
      ),
    );

    if (mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          description,
          Row(
            spacing: WsSpacing.sm,
            children: [
              Expanded(child: button),
              _RefreshButton(controller: controller, size: 44),
            ],
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.md,
            children: [description, button],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: WsSpacing.lg,
          children: [
            Expanded(child: description),
            button,
          ],
        );
      },
    );
  }
}

class _DisconnectedActions extends StatelessWidget {
  const _DisconnectedActions({
    required this.controller,
    required this.onConnect,
  });

  final WhatsAppConnectionController controller;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final failed = controller.isFailed;
    final starting = controller.isStarting;
    final disabled = controller.isDisabled;
    final mobile = MediaQuery.sizeOf(context).width < 800;
    final button = Semantics(
      identifier: 'settings.messages.whatsapp.connect',
      button: true,
      child: FilledButton.icon(
        onPressed: disabled || starting ? null : onConnect,
        style: FilledButton.styleFrom(
          padding: EdgeInsets.symmetric(
            horizontal: mobile ? 16 : 14,
            vertical: mobile ? 10 : 8,
          ),
          minimumSize: mobile ? const Size(0, 44) : null,
          iconSize: mobile ? 18 : 16,
          textStyle: WsTextStyles.bodySm.copyWith(
            fontWeight: mobile ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        icon: starting
            ? SizedBox.square(
                dimension: mobile ? 18 : 16,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: WsColors.onPrimary,
                ),
              )
            : Icon(
                failed ? Symbols.refresh : Symbols.qr_code_2,
                size: mobile ? 18 : 16,
              ),
        label: Text(
          starting
              ? 'Conectando...'
              : failed
              ? 'Reconectar WhatsApp'
              : 'Conectar WhatsApp',
        ),
      ),
    );

    final hint = Text(
      'Os toggles de envio automático dependem desta conexão.',
      style: WsTextStyles.labelMd.copyWith(
        fontWeight: FontWeight.w400,
        color: WsColors.textMuted,
      ),
    );

    if (mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.sm,
        children: [
          SizedBox(width: double.infinity, child: button),
          Row(
            spacing: WsSpacing.sm,
            children: [
              Expanded(child: hint),
              _RefreshButton(controller: controller, size: 44),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.sm,
      children: [button, hint],
    );
  }
}
