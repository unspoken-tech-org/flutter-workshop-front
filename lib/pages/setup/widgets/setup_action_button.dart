import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../setup_controller.dart';

class SetupActionButton extends StatelessWidget {
  final SetupController controller;
  final VoidCallback onPressed;

  const SetupActionButton({
    super.key,
    required this.controller,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 800;
    final isLoading = controller.isLoading;
    final isSuccess = controller.isSuccess;

    final ButtonStyle? style = mobile
        ? FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            textStyle: WsTextStyles.labelLg.copyWith(
              fontWeight: FontWeight.w500,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(WsRadius.sm),
            ),
            disabledBackgroundColor: isLoading
                ? WsColors.primary.withValues(alpha: 0.75)
                : isSuccess
                ? WsColors.success
                : null,
            disabledForegroundColor: (isLoading || isSuccess)
                ? WsColors.onPrimary
                : null,
          )
        : isLoading
        ? FilledButton.styleFrom(
            disabledBackgroundColor: WsColors.primary.withValues(alpha: 0.75),
            disabledForegroundColor: WsColors.onPrimary,
          )
        : isSuccess
        ? FilledButton.styleFrom(
            disabledBackgroundColor: WsColors.success,
            disabledForegroundColor: WsColors.onPrimary,
          )
        : null;

    return SizedBox(
      width: double.infinity,
      child: Semantics(
        identifier: 'setup.submit',
        child: FilledButton(
          onPressed: (isLoading || isSuccess) ? null : onPressed,
          style: style,
          child: _ButtonContent(isLoading: isLoading, isSuccess: isSuccess),
        ),
      ),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  final bool isLoading;
  final bool isSuccess;

  const _ButtonContent({required this.isLoading, required this.isSuccess});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: WsColors.onPrimary,
            ),
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text('Conectando...', overflow: TextOverflow.ellipsis),
          ),
        ],
      );
    }

    if (isSuccess) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Symbols.check, size: 18, color: WsColors.onPrimary),
          SizedBox(width: 8),
          Flexible(child: Text('Conectado', overflow: TextOverflow.ellipsis)),
        ],
      );
    }

    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text('Conectar ao Servidor', overflow: TextOverflow.ellipsis),
        ),
        SizedBox(width: 8),
        Icon(Symbols.arrow_forward, size: 18, color: WsColors.onPrimary),
      ],
    );
  }
}
