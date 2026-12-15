import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Rótulo externo de campo de formulário, exibido acima da caixa.
///
/// Na fonte do Stitch: `text-body-sm font-medium text-ink` com 6px até o
/// campo.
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
          style: WsTextStyles.bodySm.copyWith(
            fontWeight: FontWeight.w500,
            color: WsColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}
