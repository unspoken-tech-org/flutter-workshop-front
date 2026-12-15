import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

class SplashPage extends StatelessWidget {
  static const route = '/splash';

  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WsColors.surfaceSubtle,
      body: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: WsColors.primary),
              const SizedBox(height: 16),
              Text(
                'Restaurando sessão...',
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
