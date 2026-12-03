import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_templates_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/notification_template_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';

/// Conteúdo da seção "Mensagens" de Configurações.
class NotificationTemplatesSection extends StatelessWidget {
  const NotificationTemplatesSection({super.key, required this.controller});

  final NotificationTemplatesController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading) {
      return const _NotificationTemplatesLoading();
    }
    if (controller.hasLoadError) {
      return _NotificationTemplatesLoadError(onRetry: controller.retry);
    }
    if (controller.drafts.isEmpty) {
      return const _NotificationTemplatesEmpty();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.lg,
      children: [
        const _NotificationTemplatesHeader(),
        for (final draft in controller.drafts)
          NotificationTemplateCard(
            key: ValueKey(draft.key),
            draft: draft,
            isMutating: controller.isMutating,
            isWorking: controller.isWorkingOn(draft.key),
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

class _NotificationTemplatesHeader extends StatelessWidget {
  const _NotificationTemplatesHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.md,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: WsColors.primaryTint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.chat_bubble_outline,
            size: 20,
            color: WsColors.primary,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.xs,
            children: [
              Text(
                'Mensagens',
                style: WsTextStyles.sectionTitle.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Text(
                'Textos enviados automaticamente aos clientes quando a OS é '
                'criada ou fica pronta. Desative o envio ou personalize cada '
                'mensagem.',
                style: WsTextStyles.bodySmall.copyWith(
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

class _NotificationTemplatesLoading extends StatelessWidget {
  const _NotificationTemplatesLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.lg,
      children: [
        const _NotificationTemplatesHeader(),
        for (var index = 0; index < 2; index++)
          const WsCard(
            child: Column(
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
  const _NotificationTemplatesLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.md,
        children: [
          Text(
            'Não foi possível carregar as mensagens.',
            style: WsTextStyles.cardTitle.copyWith(color: WsColors.textPrimary),
          ),
          Text(
            'Verifique a conexão e tente novamente.',
            style: WsTextStyles.bodySmall.copyWith(
              color: WsColors.textSecondary,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              identifier: 'settings.messages.retry',
              button: true,
              child: OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Tentar novamente'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTemplatesEmpty extends StatelessWidget {
  const _NotificationTemplatesEmpty();

  @override
  Widget build(BuildContext context) {
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.sm,
        children: [
          Text(
            'Nenhuma mensagem configurada.',
            style: WsTextStyles.cardTitle.copyWith(color: WsColors.textPrimary),
          ),
          Text(
            'Assim que a API disponibilizar os templates, eles aparecerão aqui.',
            style: WsTextStyles.bodySmall.copyWith(
              color: WsColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
