import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_templates_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/notification_templates_section.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:provider/provider.dart';

/// Tela Configurações → Mensagens: edição dos templates de notificação.
class SettingsPage extends StatelessWidget {
  static const route = '/settings';

  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final controller = NotificationTemplatesController(
          notificationTemplateRepository: context
              .read<NotificationTemplateRepository>(),
        );
        unawaited(controller.load());
        return controller;
      },
      child: const ProviderUiMessageListener<NotificationTemplatesController>(
        child: _SettingsView(),
      ),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<NotificationTemplatesController>();

    return WsScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [
                const WsPageHeader(
                  title: 'Configurações',
                  subtitle: 'Preferências da oficina e mensagens automáticas.',
                ),
                NotificationTemplatesSection(controller: controller),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
