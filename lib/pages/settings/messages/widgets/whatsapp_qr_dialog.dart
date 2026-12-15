import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/settings/messages/whatsapp_connection_controller.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Modal de pareamento: mostra o QR Code atual e fecha sozinho quando o
/// WhatsApp conecta. Enquanto está aberto, mantém o polling do controller.
class WhatsAppQrDialog extends StatefulWidget {
  const WhatsAppQrDialog({super.key, required this.controller});

  final WhatsAppConnectionController controller;

  static Future<void> show(
    BuildContext context,
    WhatsAppConnectionController controller,
  ) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WhatsAppQrDialog(controller: controller),
    );
  }

  @override
  State<WhatsAppQrDialog> createState() => _WhatsAppQrDialogState();
}

class _WhatsAppQrDialogState extends State<WhatsAppQrDialog> {
  bool _closeScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_closeWhenConnected);
    widget.controller.startPolling();
  }

  void _closeWhenConnected() {
    if (!mounted || _closeScheduled || !widget.controller.isConnected) return;
    _closeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_closeWhenConnected);
    widget.controller.stopPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final session = controller.session;
        final needsRetry =
            session != null && (session.isFailed || session.isUnavailable);

        return WsDialog(
          title: 'Conectar WhatsApp',
          subtitle:
              'Escaneie o código com o WhatsApp do celular que enviará as '
              'mensagens automáticas.',
          icon: Symbols.qr_code_2,
          tone: session?.isFailed == true
              ? WsDialogTone.warning
              : WsDialogTone.primary,
          size: WsDialogSize.sm,
          semanticsPrefix: 'settings.messages.whatsapp.qr',
          body: _QrBody(controller: controller),
          secondaryAction: needsRetry
              ? WsDialogAction(
                  label: 'Gerar novo código',
                  icon: Symbols.refresh,
                  semanticsIdentifier: 'settings.messages.whatsapp.qr.retry',
                  onPressed: () => unawaited(controller.connect()),
                )
              : null,
          primaryAction: WsDialogAction(
            label: 'Fechar',
            semanticsIdentifier: 'settings.messages.whatsapp.qr.dismiss',
            onPressed: () => Navigator.of(context).pop(),
          ),
        );
      },
    );
  }
}

class _QrBody extends StatelessWidget {
  const _QrBody({required this.controller});

  final WhatsAppConnectionController controller;

  @override
  Widget build(BuildContext context) {
    final session = controller.session;
    final qrCode = controller.qrCode;

    if (controller.isConnected) {
      return const WsDialogCallout(
        tone: WsDialogTone.success,
        icon: Symbols.check_circle,
        child: Text('WhatsApp conectado com sucesso.'),
      );
    }

    if (session != null && (session.isDisabled || session.isUnavailable)) {
      return WsDialogCallout(
        tone: WsDialogTone.danger,
        icon: Symbols.wifi_off,
        child: Text(
          session.isDisabled
              ? 'O envio automático de WhatsApp está desabilitado neste '
                    'ambiente.'
              : 'Não foi possível falar com o serviço de WhatsApp. '
                    'Verifique o servidor e tente novamente.',
          style: WsTextStyles.bodySmall.copyWith(color: WsColors.dangerText),
        ),
      );
    }

    final bytes = qrCode?.imageBytes;
    if (controller.pollError != null && bytes == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.md,
        children: [
          Semantics(
            identifier: 'settings.messages.whatsapp.qr.pollError',
            child: WsDialogCallout(
              tone: WsDialogTone.danger,
              icon: Symbols.error_outline,
              child: Text(
                'Não foi possível atualizar o QR Code. Verifique a conexão '
                'e tente novamente.',
                style: WsTextStyles.bodySmall.copyWith(
                  color: WsColors.dangerText,
                ),
              ),
            ),
          ),
          Semantics(
            identifier: 'settings.messages.whatsapp.qr.pollRetry',
            button: true,
            child: OutlinedButton.icon(
              onPressed: controller.isRefreshing
                  ? null
                  : () => unawaited(controller.retryPoll()),
              icon: const Icon(Symbols.refresh),
              label: const Text('Tentar novamente'),
            ),
          ),
        ],
      );
    }
    if (bytes != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.md,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(WsSpacing.md),
              decoration: BoxDecoration(
                color: WsColors.surface,
                border: Border.all(color: WsColors.border),
                borderRadius: BorderRadius.circular(WsRadius.md),
              ),
              child: Semantics(
                identifier: 'settings.messages.whatsapp.qr.image',
                image: true,
                label: 'QR Code do WhatsApp',
                child: Image.memory(
                  bytes,
                  width: 232,
                  height: 232,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stackTrace) =>
                      const _QrUnavailable(),
                ),
              ),
            ),
          ),
          Text(
            'O código é atualizado automaticamente a cada poucos segundos. '
            'Se ele expirar, um novo é gerado nesta janela.',
            textAlign: TextAlign.center,
            style: WsTextStyles.bodySmall.copyWith(
              color: WsColors.textSecondary,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.md,
      children: [
        const SizedBox(
          height: 220,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: WsSpacing.md,
              children: [
                CircularProgressIndicator(),
                Text('Gerando QR Code...'),
              ],
            ),
          ),
        ),
        Text(
          'Status atual: ${session?.statusLabel ?? 'Verificando...'}. '
          'O código aparece aqui assim que a sessão estiver pronta.',
          textAlign: TextAlign.center,
          style: WsTextStyles.bodySmall.copyWith(color: WsColors.textSecondary),
        ),
      ],
    );
  }
}

class _QrUnavailable extends StatelessWidget {
  const _QrUnavailable();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 232,
      height: 232,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: WsSpacing.sm,
          children: [
            Icon(Symbols.qr_code_2, size: 48, color: WsColors.textMuted),
            Text('QR Code indisponível'),
          ],
        ),
      ),
    );
  }
}
