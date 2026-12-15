import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_templates_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/whatsapp_connection_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/notification_templates_section.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/whatsapp_connection_card.dart';
import 'package:flutter_workshop_front/pages/settings/widgets/app_version_label.dart';
import 'package:flutter_workshop_front/pages/settings/widgets/font_scale_settings_card.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:provider/provider.dart';

/// Tela Configurações → Mensagens: conexão do WhatsApp e edição dos templates.
class SettingsPage extends StatelessWidget {
  static const route = '/settings';

  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) {
            final controller = NotificationTemplatesController(
              notificationTemplateRepository: context
                  .read<NotificationTemplateRepository>(),
            );
            unawaited(controller.load());
            return controller;
          },
        ),
        ChangeNotifierProvider(
          create: (context) {
            final controller = WhatsAppConnectionController(
              repository: context.read<WhatsAppSessionRepository>(),
            );
            unawaited(controller.load());
            return controller;
          },
        ),
      ],
      child: const ProviderUiMessageListener<NotificationTemplatesController>(
        child: ProviderUiMessageListener<WhatsAppConnectionController>(
          child: _SettingsView(),
        ),
      ),
    );
  }
}

class _SettingsView extends StatefulWidget {
  const _SettingsView();

  @override
  State<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<_SettingsView> {
  static const double _mobileBreakpoint = 800;

  /// Conteúdo principal em `max-w-5xl` (1024px) incluindo o padding lateral
  /// de 32px do Stitch.
  static const double _contentMaxWidth = 1024 - 2 * WsSpacing.pageMargin;

  /// Mantém o rascunho e o foco do editor ao cruzar o breakpoint entre o
  /// cabeçalho fixo (desktop) e o cabeçalho dentro do scroll (mobile).
  final GlobalKey _contentKey = GlobalKey(debugLabel: 'settings.content');

  @override
  Widget build(BuildContext context) {
    final templatesController = context
        .watch<NotificationTemplatesController>();
    final whatsAppController = context.read<WhatsAppConnectionController>();
    final fontScaleController = context.read<FontScaleController>();
    final isMobile = MediaQuery.sizeOf(context).width < _mobileBreakpoint;

    final content = Column(
      key: _contentKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.xl,
      children: [
        FontScaleSettingsCard(controller: fontScaleController),
        WhatsAppConnectionCard(controller: whatsAppController),
        ListenableBuilder(
          listenable: whatsAppController,
          builder: (context, _) => NotificationTemplatesSection(
            controller: templatesController,
            switchesEnabled: whatsAppController.canEnableTemplates,
            disabledNotice: whatsAppController.templatesDisabledNotice,
          ),
        ),
        const AppVersionLabel(),
      ],
    );

    return WsScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: isMobile
          ? SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                WsSpacing.lg,
                WsSpacing.xl,
                WsSpacing.lg,
                WsSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: WsSpacing.xl,
                children: [
                  const WsPageHeader(
                    title: 'Configurações',
                    subtitle:
                        'Preferências da oficina e mensagens automáticas.',
                  ),
                  content,
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: WsSpacing.pageMargin,
                    vertical: WsSpacing.lg,
                  ),
                  decoration: const BoxDecoration(
                    color: WsColors.surface,
                    border: Border(bottom: BorderSide(color: WsColors.border)),
                  ),
                  child: const WsPageHeader(
                    title: 'Configurações',
                    subtitle:
                        'Preferências da oficina e mensagens automáticas.',
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: WsSpacing.pageMargin,
                      vertical: WsSpacing.xl,
                    ),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _contentMaxWidth,
                        ),
                        child: content,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
