import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';

/// Tela única exibida quando o `AppConfig` do build é inválido.
///
/// Substitui o crash na primeira requisição: o app abre, diz o que falta e
/// não monta nenhuma dependência.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: WsTheme.light(),
      home: Scaffold(
        backgroundColor: WsColors.surfaceSubtle,
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(WsSpacing.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.settings_outlined,
                    size: 48,
                    color: WsColors.textMuted,
                  ),
                  const SizedBox(height: WsSpacing.lg),
                  Text(
                    'Configuração do aplicativo inválida',
                    textAlign: TextAlign.center,
                    style: WsTextStyles.headlineMd.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: WsSpacing.md),
                  SelectableText(
                    message,
                    textAlign: TextAlign.center,
                    style: WsTextStyles.bodyMd.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: WsSpacing.md),
                  Text(
                    'Reinstale o aplicativo ou contate o suporte.',
                    textAlign: TextAlign.center,
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
