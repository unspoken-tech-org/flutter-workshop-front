import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Rótulo externo de campo de formulário, exibido acima da caixa.
class WsFieldLabel extends StatelessWidget {
  final String text;

  const WsFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: WsTextStyles.fieldLabel.copyWith(color: WsColors.textPrimary),
        ),
        const SizedBox(height: WsSpacing.sm),
      ],
    );
  }
}
