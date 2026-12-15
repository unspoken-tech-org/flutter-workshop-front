import 'package:flutter/material.dart';

/// Cores de marcas de terceiros. Ficam fora da paleta "Bancada" porque
/// representam a identidade da marca, não um papel do Design System.
abstract final class WsBrandColors {
  /// Verde sólido do balão do WhatsApp calibrado para contraste >= 3,5:1
  /// com o fone branco em tamanhos compactos (16–32px).
  static const Color whatsappBubble = Color(0xFF1C9E4F);

  /// Verde-petróleo do WhatsApp para texto/ícone de ação.
  static const Color whatsappTeal = Color(0xFF128C7E);

  /// Branco do balão e do telefone do logo.
  static const Color whatsappGlyph = Color(0xFFFFFFFF);
}
