import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WsScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(WsSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: Image.asset(
                  'assets/images/not_found.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: WsSpacing.lg),
              Text(
                'Página não encontrada',
                textAlign: TextAlign.center,
                style: WsTextStyles.displaySm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              const SizedBox(height: WsSpacing.sm),
              Text(
                'O conteúdo que você está procurando não existe.',
                textAlign: TextAlign.center,
                style: WsTextStyles.bodyMd.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
