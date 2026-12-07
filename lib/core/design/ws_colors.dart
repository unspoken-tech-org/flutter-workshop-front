import 'dart:ui';

abstract final class WsColors {
  // Marca.
  static const Color primary = Color(0xFF4338CA);
  static const Color primaryDark = Color(0xFF312E81);
  static const Color primaryLight = Color(0xFFE0E7FF);

  /// Fundo suave de elementos com destaque primário (chips, seleção).
  static const Color primaryTint = Color(0xFFEEF2FF);

  /// Borda de elementos com destaque primário.
  static const Color primaryBorder = Color(0xFFC7D2FE);

  /// Overlay de toque (splash/highlight) sobre superfícies claras: 10% da
  /// primária, no lugar do cinza neutro do Material.
  static const Color primaryOverlay = Color(0x1A4338CA);

  static const Color secondaryDark = Color(0xFF15803D);
  static const Color secondaryLight = Color(0xFFBBF7D0);

  // Neutros.
  //
  // Escala de texto da Opção B (alta legibilidade): os três tons ficam em
  // contraste >= 7.0 (WCAG AAA) sobre `surface` e `surfaceSubtle`.
  static const Color textPrimary = Color(0xFF0B1220);
  static const Color textSecondary = Color(0xFF374151);

  /// Ícones e textos desabilitados ou de apoio (chevrons, placeholders).
  static const Color textMuted = Color(0xFF4B5563);
  static const Color border = Color(0xFFE2E8F0);

  /// Fundo de tela (scaffold) e superfícies suaves.
  static const Color surfaceSubtle = Color(0xFFF6F8FA);

  // Superfícies (fundo de tela é `surfaceSubtle`).
  static const Color surface = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFB91C1C);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSecondary = Color(0xFF000000);
  static const Color onBackground = Color(0xFF000000);
  static const Color onSurface = Color(0xFF000000);

  // Garantia.
  static const Color warrantyBg = Color(0xFFECFDF5);
  static const Color warrantyBorder = Color(0xFFA7F3D0);
  static const Color warrantyText = Color(0xFF065F46);

  // Tons de estado (badges, banners e callouts de modal).
  static const Color successTint = Color(0xFFECFDF5);
  static const Color successText = Color(0xFF065F46);
  static const Color warningTint = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color warningText = Color(0xFF92400E);
  static const Color dangerTint = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);
  static const Color dangerText = Color(0xFF991B1B);

  // Estados.
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color info = Color(0xFF2563EB);
  static const Color danger = Color(0xFFDC2626);
  static const Color light = Color(0xFFE2E8F0);
  static const Color dark = Color(0xFF1E293B);

  /// Borda de campo/combobox com valor escolhido (seleção confirmada).
  static const Color selectedBorder = Color(0xFF6EE7B7);
}
