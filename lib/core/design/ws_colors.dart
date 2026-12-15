import 'dart:ui';

abstract final class WsColors {
  // Marca.
  static const Color primary = Color(0xFF1D4ED8);
  static const Color primaryDark = Color(0xFF1E40AF);
  static const Color primaryLight = Color(0xFFDBEAFE);

  /// Texto sobre `primaryTint` (`on-primary-container` no DESIGN.md).
  static const Color primaryDeep = Color(0xFF1E3A8A);

  /// Fundo suave de elementos com destaque primário (chips, seleção).
  static const Color primaryTint = Color(0xFFEFF6FF);

  /// Borda de elementos com destaque primário.
  static const Color primaryBorder = Color(0xFFBFDBFE);

  /// Overlay de toque (splash/highlight) sobre superfícies claras: 10% da
  /// primária, no lugar do cinza neutro do Material.
  static const Color primaryOverlay = Color(0x1A1D4ED8);

  static const Color secondary = Color(0xFF4D5B94);
  static const Color secondaryDark = Color(0xFF15803D);
  static const Color secondaryLight = Color(0xFFBBF7D0);

  // Neutros.
  //
  // Textos principais e secundários mantêm contraste AAA (>= 7:1); o tom
  // auxiliar (`textMuted`) segue o Stitch (`#6B6B63`) com AA (>= 4,5:1),
  // sobre `surface` e `surfaceSubtle`.
  static const Color textPrimary = Color(0xFF161614);
  static const Color textSecondary = Color(0xFF52524C);

  /// Ícones e textos desabilitados ou de apoio (chevrons, placeholders).
  static const Color textMuted = Color(0xFF6B6B63);
  static const Color border = Color(0xFFE3E3DD);

  /// Borda reforçada (cards/elementos em hover).
  static const Color borderStrong = Color(0xFFCFCFC7);

  /// Fundo de tela (scaffold) e superfícies suaves.
  static const Color surfaceSubtle = Color(0xFFF6F6F3);

  // Superfícies (fundo de tela é `surfaceSubtle`).
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceHover = Color(0xFFF8F8F6);
  static const Color surfaceContainerLow = Color(0xFFF1F1ED);
  static const Color surfaceContainer = Color(0xFFEAEAE4);
  static const Color surfaceContainerHigh = Color(0xFFE3E3DD);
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
  static const Color successText = Color(0xFF14532D);
  static const Color warningTint = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color warningText = Color(0xFF78350F);
  static const Color dangerTint = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);
  static const Color dangerText = Color(0xFF7F1D1D);

  // Estados.
  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFB45309);
  static const Color info = Color(0xFF0369A1);
  static const Color infoTint = Color(0xFFF0F9FF);
  static const Color danger = Color(0xFFB91C1C);
  static const Color violet = Color(0xFF6D28D9);
  static const Color violetTint = Color(0xFFF5F3FF);
  static const Color violetBorder = Color(0xFFDDD6FE);
  static const Color light = Color(0xFFE2E8F0);
  static const Color dark = Color(0xFF1E293B);

  /// Borda de campo/combobox com valor escolhido (seleção confirmada).
  static const Color selectedBorder = Color(0xFF6EE7B7);
}
