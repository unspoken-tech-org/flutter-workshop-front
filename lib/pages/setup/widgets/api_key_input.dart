import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_field_label.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../setup_controller.dart';

class ApiKeyInput extends StatelessWidget {
  final SetupController controller;
  final TextEditingController apiKeyController;
  final VoidCallback onSubmitted;
  final VoidCallback onChanged;

  const ApiKeyInput({
    super.key,
    required this.controller,
    required this.apiKeyController,
    required this.onSubmitted,
    required this.onChanged,
  });

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(WsRadius.sm),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 800;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final verticalPadding = mobile ? (keyboardOpen ? 11.0 : 13.0) : 10.0;
    final hasError = controller.errorMessage != null;
    final isSuccess = controller.isSuccess;
    final isEnabled = !controller.isLoading && !isSuccess;
    final borderColor = hasError
        ? WsColors.danger
        : isSuccess
        ? WsColors.success
        : WsColors.border;
    final focusedBorderColor = hasError
        ? WsColors.danger
        : isSuccess
        ? WsColors.success
        : WsColors.primary;
    final feedbackColor = hasError
        ? WsColors.danger
        : isSuccess
        ? WsColors.success
        : WsColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const WsFieldLabel('Chave de API'),
        Semantics(
          identifier: 'setup.apiKey',
          child: TextField(
            controller: apiKeyController,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            enabled: isEnabled,
            onSubmitted: (_) => onSubmitted(),
            onChanged: (_) => onChanged(),
            style: WsTextStyles.bodyMd.copyWith(
              fontFamily: WsFonts.mono,
              color: WsColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Insira a sua Chave de API',
              hintStyle: WsFieldDecoration.hintTextStyle,
              filled: true,
              fillColor: WidgetStateColor.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? WsColors.surface
                    : WsColors.surfaceContainerLow,
              ),
              isDense: true,
              contentPadding: EdgeInsets.fromLTRB(
                0,
                verticalPadding,
                16,
                verticalPadding,
              ),
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 14, right: 10),
                child: Icon(
                  Symbols.vpn_key,
                  size: 20,
                  color: WsColors.textMuted,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 44,
                maxWidth: 44,
                minHeight: 20,
                maxHeight: 20,
              ),
              border: _border(borderColor),
              enabledBorder: _border(borderColor),
              disabledBorder: _border(borderColor),
              focusedBorder: _border(focusedBorderColor, width: 2),
              errorBorder: _border(WsColors.danger),
              focusedErrorBorder: _border(WsColors.danger, width: 2),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _FeedbackRow(
              icon: Symbols.error_outline,
              color: feedbackColor,
              message: controller.errorMessage!,
            ),
          ),
        if (isSuccess)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _FeedbackRow(
              icon: Symbols.check_circle,
              color: feedbackColor,
              message: 'Conexão estabelecida com sucesso! Redirecionando...',
            ),
          ),
      ],
    );
  }
}

class _FeedbackRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;

  const _FeedbackRow({
    required this.icon,
    required this.color,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            message,
            style: WsTextStyles.bodySm.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
