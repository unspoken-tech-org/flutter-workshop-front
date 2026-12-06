import 'dart:ui';

abstract final class WsColors {
  // Marca.
  static const Color primary = Color(0xFF3F51B5);
  static const Color primaryDark = Color(0xFF303F9F);
  static const Color primaryLight = Color(0xFFC5CAE9);

  /// Fundo suave de elementos com destaque primário (chips, seleção).
  static const Color primaryTint = Color(0xFFEEF2FF);

  /// Borda de elementos com destaque primário.
  static const Color primaryBorder = Color(0xFFC7D2FE);

  /// Overlay de toque (splash/highlight) sobre superfícies claras: 12% da
  /// primária, no lugar do cinza neutro do Material.
  static const Color primaryOverlay = Color(0x1F3F51B5);

  static const Color secondaryDark = Color(0xFF388E3C);
  static const Color secondaryLight = Color(0xFFC8E6C9);

  // Neutros.
  //
  // Escala de texto da Opção B (alta legibilidade): os três tons ficam em
  // contraste >= 7.0 (WCAG AAA) sobre `surface` e `surfaceSubtle`.
  static const Color textPrimary = Color(0xFF0B1220);
  static const Color textSecondary = Color(0xFF374151);

  /// Ícones e textos desabilitados ou de apoio (chevrons, placeholders).
  static const Color textMuted = Color(0xFF4B5563);
  static const Color border = Color(0xFFE5E7EB);

  /// Fundo de tela (scaffold) e superfícies suaves.
  static const Color surfaceSubtle = Color(0xFFF8FAFC);

  // Superfícies (fundo de tela é `surfaceSubtle`).
  static const Color surface = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFB00020);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSecondary = Color(0xFF000000);
  static const Color onBackground = Color(0xFF000000);
  static const Color onSurface = Color(0xFF000000);

  // Garantia.
  static const Color warrantyBg = Color(0xFFDCFCE7);
  static const Color warrantyBorder = Color(0xFF86EFAC);
  static const Color warrantyText = Color(0xFF166534);

  // Tons de estado (badges, banners e callouts de modal).
  static const Color successTint = Color(0xFFDCFCE7);
  static const Color successText = Color(0xFF166534);
  static const Color warningTint = Color(0xFFFEF3C7);
  static const Color warningBorder = Color(0xFFFCD34D);
  static const Color warningText = Color(0xFFB45309);
  static const Color dangerTint = Color(0xFFFEE2E2);
  static const Color dangerBorder = Color(0xFFFCA5A5);
  static const Color dangerText = Color(0xFF991B1B);

  // Estados.
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color info = Color(0xFF2196F3);
  static const Color danger = Color(0xFFD32F2F);
  static const Color light = Color(0xFFE0E0E0);
  static const Color dark = Color(0xFF212121);

  /// Borda de campo/combobox com valor escolhido (seleção confirmada).
  static const Color selectedBorder = Color(0xFF6EE7B7);
}
