import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_templates_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/notification_template_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Conteúdo da seção "Mensagens" de Configurações.
class NotificationTemplatesSection extends StatelessWidget {
  const NotificationTemplatesSection({
    super.key,
    required this.controller,
    this.switchesEnabled = true,
    this.disabledNotice,
  });

  final NotificationTemplatesController controller;

  /// Falso enquanto o WhatsApp não está conectado: os toggles ficam travados.
  final bool switchesEnabled;

  /// Explicação exibida acima dos cards quando os toggles estão travados.
  final String? disabledNotice;

  @override
  Widget build(BuildContext context) {
    final notice = switchesEnabled ? null : disabledNotice;
    if (controller.isLoading) {
      return _NotificationTemplatesLoading(notice: notice);
    }
    if (controller.hasLoadError) {
      return _NotificationTemplatesLoadError(
        onRetry: controller.retry,
        notice: notice,
      );
    }
    if (controller.drafts.isEmpty) {
      return _NotificationTemplatesEmpty(notice: notice);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.lg,
      children: [
        const _NotificationTemplatesHeader(),
        if (notice != null) _TemplatesBlockedNotice(message: notice),
        for (final draft in controller.drafts)
          NotificationTemplateCard(
            key: ValueKey(draft.key),
            draft: draft,
            isMutating: controller.isMutating,
            isWorking: controller.isWorkingOn(draft.key),
            switchesEnabled: switchesEnabled,
            onBodyChanged: (body) => controller.updateBody(draft.key, body),
            onEnabledChanged: (enabled) =>
                unawaited(controller.setEnabled(draft.key, enabled)),
            onRestoreDefault: () =>
                unawaited(controller.restoreDefault(draft.key)),
            onSave: () => unawaited(controller.saveBody(draft.key)),
          ),
      ],
    );
  }
}

class _TemplatesBlockedNotice extends StatelessWidget {
  const _TemplatesBlockedNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'settings.messages.whatsapp.blockedNotice',
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: WsColors.warningTint,
          border: Border.all(color: WsColors.warning.withValues(alpha: 0.25)),
          borderRadius: BorderRadius.circular(WsRadius.sm),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            const Icon(Symbols.link_off, size: 16, color: WsColors.warning),
            Expanded(
              child: Text(
                message,
                style: WsTextStyles.bodySm.copyWith(color: WsColors.warning),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTemplatesHeader extends StatelessWidget {
  const _NotificationTemplatesHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: WsSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.md,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: WsColors.primaryTint,
              borderRadius: BorderRadius.circular(WsRadius.sm),
            ),
            child: const Icon(
              Symbols.chat_bubble_outline,
              size: 20,
              color: WsColors.primary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  'Mensagens',
                  style: WsTextStyles.headlineMd.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
                Text(
                  'Textos enviados automaticamente aos clientes quando a OS é '
                  'criada ou fica pronta. Desative o envio ou personalize cada '
                  'mensagem.',
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTemplatesLoading extends StatelessWidget {
  const _NotificationTemplatesLoading({this.notice});

  final String? notice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.lg,
      children: [
        const _NotificationTemplatesHeader(),
        if (notice != null) _TemplatesBlockedNotice(message: notice!),
        for (var index = 0; index < 2; index++)
          WsCard(
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 800 ? 16 : 20,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: WsSpacing.md,
              children: [
                ShimmerContainer(width: 180, height: 18),
                ShimmerContainer(width: 320, height: 12),
                ShimmerContainer(height: 120),
                ShimmerContainer(height: 60),
              ],
            ),
          ),
      ],
    );
  }
}

class _NotificationTemplatesLoadError extends StatelessWidget {
  const _NotificationTemplatesLoadError({required this.onRetry, this.notice});

  final VoidCallback onRetry;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.lg,
      children: [
        const _NotificationTemplatesHeader(),
        if (notice != null) _TemplatesBlockedNotice(message: notice!),
        WsCard(
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 800 ? 16 : 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.sm,
            children: [
              const Center(
                child: Icon(
                  Symbols.error_outline,
                  size: 24,
                  color: WsColors.danger,
                ),
              ),
              Text(
                'Não foi possível carregar as mensagens.',
                textAlign: TextAlign.center,
                style: WsTextStyles.titleSm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Text(
                'Verifique a conexão e tente novamente.',
                textAlign: TextAlign.center,
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
              const SizedBox(height: WsSpacing.xs),
              Center(
                child: Semantics(
                  identifier: 'settings.messages.retry',
                  button: true,
                  child: OutlinedButton.icon(
                    onPressed: onRetry,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: MediaQuery.sizeOf(context).width < 800
                            ? 10
                            : 8,
                      ),
                      minimumSize: MediaQuery.sizeOf(context).width < 800
                          ? const Size(0, 44)
                          : null,
                      iconSize: 16,
                      textStyle: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    icon: Icon(
                      Symbols.refresh,
                      size: MediaQuery.sizeOf(context).width < 800 ? 18 : 16,
                    ),
                    label: const Text('Tentar novamente'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NotificationTemplatesEmpty extends StatelessWidget {
  const _NotificationTemplatesEmpty({this.notice});

  final String? notice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.lg,
      children: [
        const _NotificationTemplatesHeader(),
        if (notice != null) _TemplatesBlockedNotice(message: notice!),
        WsCard(
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 800 ? 16 : 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.sm,
            children: [
              Text(
                'Nenhuma mensagem configurada.',
                style: WsTextStyles.titleSm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Text(
                'Assim que a API disponibilizar os templates, eles aparecerão '
                'aqui.',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
