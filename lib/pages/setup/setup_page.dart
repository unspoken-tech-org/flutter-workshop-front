import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/setup/setup_controller.dart';
import 'package:flutter_workshop_front/pages/setup/widgets/api_key_input.dart';
import 'package:flutter_workshop_front/pages/setup/widgets/setup_action_button.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

class SetupPage extends StatefulWidget {
  static const route = '/setup';
  final SetupController? controller;

  const SetupPage({super.key, this.controller});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final TextEditingController _apiKeyTextController = TextEditingController();
  late final SetupController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        widget.controller ??
        SetupController(authService: context.read<AuthService>());

    unawaited(
      _controller.init().then((_) {
        if (!mounted) return;
        if (_controller.apiKey.isNotEmpty) {
          _apiKeyTextController.text = _controller.apiKey;
        }
      }),
    );
  }

  @override
  void dispose() {
    _apiKeyTextController.dispose();
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: Consumer<SetupController>(
        builder: (context, controller, child) {
          return Scaffold(
            backgroundColor: WsColors.surfaceSubtle,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 640;
                  final minContentHeight = constraints.maxHeight > 96
                      ? constraints.maxHeight - 96
                      : 0.0;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 48,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minContentHeight),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const _SetupBrand(),
                            const SizedBox(height: 24),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: SizedBox(
                                width: double.infinity,
                                child: _SetupCard(
                                  compact: isCompact,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Configuração Inicial',
                                        style: WsTextStyles.displaySm.copyWith(
                                          color: WsColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Para começar a utilizar o sistema, insira a chave de acesso fornecida pelo seu administrador.',
                                        style: WsTextStyles.bodyMd.copyWith(
                                          color: WsColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      ApiKeyInput(
                                        controller: controller,
                                        apiKeyController: _apiKeyTextController,
                                        onSubmitted: () =>
                                            _submit(context, controller),
                                        onChanged: () => setState(() {}),
                                      ),
                                      const SizedBox(height: 20),
                                      SetupActionButton(
                                        controller: controller,
                                        onPressed: () =>
                                            _submit(context, controller),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            const _SetupFooter(),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit(BuildContext context, SetupController controller) async {
    final success = await controller.authenticate(_apiKeyTextController.text);
    if (success && context.mounted) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        context.go(HomePage.route);
      }
    }
  }
}

class _SetupBrand extends StatelessWidget {
  const _SetupBrand();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: WsColors.primary,
            borderRadius: BorderRadius.circular(WsRadius.md),
          ),
          child: const Icon(Symbols.dns, size: 24, color: WsColors.onPrimary),
        ),
        const SizedBox(height: 12),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Eletroluk WorkShop',
              textAlign: TextAlign.center,
              style: WsTextStyles.headlineMd.copyWith(
                color: WsColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Gestão de Oficina',
              textAlign: TextAlign.center,
              style: WsTextStyles.bodySm.copyWith(
                color: WsColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SetupCard extends StatelessWidget {
  final bool compact;
  final Widget child;

  const _SetupCard({required this.compact, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 24 : 32),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.lg),
        border: Border.all(color: WsColors.border),
      ),
      child: child,
    );
  }
}

class _SetupFooter extends StatelessWidget {
  const _SetupFooter();

  @override
  Widget build(BuildContext context) {
    return Text(
      '© Eletroluk WorkShop. Todos os direitos reservados.',
      textAlign: TextAlign.center,
      style: WsTextStyles.labelMd.copyWith(
        fontWeight: FontWeight.w400,
        color: WsColors.textMuted,
      ),
    );
  }
}
