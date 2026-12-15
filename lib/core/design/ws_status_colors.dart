import 'dart:ui';

import 'package:flutter_workshop_front/core/design/ws_colors.dart';

/// Par cor de texto / fundo de um status de OS (badges, chips e banners).
class WsStatusColorPair {
  const WsStatusColorPair({required this.foreground, required this.background});

  final Color foreground;
  final Color background;
}

/// Paleta de status do Design System "Bancada — Precisão Técnica"
/// (extraída do `tailwind.config` da tela "Início (Cards)" do Stitch).
abstract final class WsStatusColors {
  static const WsStatusColorPair novo = WsStatusColorPair(
    foreground: Color(0xFF475569),
    background: Color(0xFFF1F5F9),
  );

  static const WsStatusColorPair emAndamento = WsStatusColorPair(
    foreground: WsColors.primary,
    background: WsColors.primaryTint,
  );

  static const WsStatusColorPair aguardando = WsStatusColorPair(
    foreground: Color(0xFFA16207),
    background: Color(0xFFFEFCE8),
  );

  static const WsStatusColorPair aprovado = WsStatusColorPair(
    foreground: Color(0xFF0E7490),
    background: Color(0xFFECFEFF),
  );

  static const WsStatusColorPair naoAprovado = WsStatusColorPair(
    foreground: Color(0xFFC2410C),
    background: Color(0xFFFFF7ED),
  );

  static const WsStatusColorPair pronto = WsStatusColorPair(
    foreground: Color(0xFF15803D),
    background: Color(0xFFF0FDF4),
  );

  static const WsStatusColorPair entregue = WsStatusColorPair(
    foreground: Color(0xFF4D7C0F),
    background: Color(0xFFF7FEE7),
  );

  static const WsStatusColorPair descartado = WsStatusColorPair(
    foreground: Color(0xFFBE185D),
    background: Color(0xFFFDF2F8),
  );
}
