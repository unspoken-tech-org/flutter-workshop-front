import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';

/// Estilo dos menus flutuantes ([MenuAnchor]) do Design System: fundo branco,
/// borda de 1px, raio [WsRadius.md] e sombra suave.
MenuStyle wsMenuStyle({required double minWidth, required double maxWidth}) =>
    MenuStyle(
      backgroundColor: const WidgetStatePropertyAll(WsColors.surface),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(8),
      shadowColor: WidgetStatePropertyAll(
        WsColors.textPrimary.withValues(alpha: 0.16),
      ),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
      minimumSize: WidgetStatePropertyAll(Size(minWidth, 0)),
      maximumSize: WidgetStatePropertyAll(Size(maxWidth, double.infinity)),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WsRadius.md)),
          side: BorderSide(color: WsColors.border),
        ),
      ),
    );
