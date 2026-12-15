import 'package:flutter/widgets.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';

/// Papéis tipográficos do Design System "Bancada — Precisão Técnica".
///
/// Títulos usam `Plus Jakarta Sans`; textos de interface herdam `Inter` do
/// tema e códigos/valores usam `JetBrains Mono` com algarismos tabulares.
/// As cores vêm do tema.
abstract final class WsTextStyles {
  // ---------------------------------------------------------------------------
  // Escala do DESIGN.md (Bancada — Precisão Técnica).
  // ---------------------------------------------------------------------------

  /// Título de destaque (`display-sm`).
  static const TextStyle displaySm = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 32 / 24,
    letterSpacing: -0.4,
  );

  /// Métrica grande de KPI (`metric-lg`).
  static const TextStyle metricLg = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 32 / 28,
    letterSpacing: -0.6,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Título de cabeçalho/seção (`headline-md`).
  static const TextStyle headlineMd = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 24 / 18,
    letterSpacing: -0.2,
  );

  /// Título curto de bloco (`title-sm`).
  static const TextStyle titleSm = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 22 / 15,
    letterSpacing: 0,
  );

  /// Texto corrido padrão (`body-md`).
  static const TextStyle bodyMd = TextStyle(
    fontFamily: WsFonts.inter,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
    letterSpacing: 0,
  );

  /// Texto corrido compacto (`body-sm`).
  static const TextStyle bodySm = TextStyle(
    fontFamily: WsFonts.inter,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 18 / 13,
    letterSpacing: 0,
  );

  /// Rótulo de campo/controle (`label-lg`).
  static const TextStyle labelLg = TextStyle(
    fontFamily: WsFonts.inter,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
    letterSpacing: 0,
  );

  /// Rótulo compacto de tabela/badge (`label-md`).
  static const TextStyle labelMd = TextStyle(
    fontFamily: WsFonts.inter,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0.2,
  );

  /// Código/valor monoespaçado (`mono-md`).
  static const TextStyle monoMd = TextStyle(
    fontFamily: WsFonts.mono,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 18 / 13,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Código/valor monoespaçado compacto (`mono-sm`).
  static const TextStyle monoSm = TextStyle(
    fontFamily: WsFonts.mono,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // ---------------------------------------------------------------------------
  // Papéis (vocabulário único do app).
  // ---------------------------------------------------------------------------

  /// Título da página (cabeçalho principal).
  static const TextStyle pageTitle = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.5,
  );

  /// Título de seção dentro da página.
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.3,
  );

  /// Título de card, linha de lista ou bloco.
  static const TextStyle cardTitle = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.35,
    letterSpacing: -0.15,
  );

  /// Rótulo de campo de formulário ou de dado.
  static const TextStyle fieldLabel = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.35,
  );

  /// Texto corrido padrão.
  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  /// Texto corrido compacto (tabelas, listas densas).
  static const TextStyle bodySmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  /// Texto auxiliar (datas, metadados, ajuda).
  ///
  /// Mantém a métrica do legado (sem `height`) porque o nome já existia.
  static const TextStyle caption = TextStyle(fontSize: 13.5);

  /// Texto de badge, pílula ou contador.
  static const TextStyle badge = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// Texto de botão.
  ///
  /// Mantém o peso do legado porque o nome já existia.
  static const TextStyle button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.bold,
  );

  // ---------------------------------------------------------------------------
  // Legado: migrado para os papéis acima e removido no fim da W2-F0
  // (PLANO_DESIGN_SYSTEM, Etapa 1). Não usar em código novo.
  // ---------------------------------------------------------------------------

  static const TextStyle h1 = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 24,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 18,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h4 = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 16,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h5 = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 14,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h6 = TextStyle(
    fontFamily: WsFonts.headline,
    fontSize: 12,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle subtitle1 = TextStyle(fontSize: 16);

  static const TextStyle subtitle2 = TextStyle(fontSize: 14);

  static const TextStyle body1 = TextStyle(fontSize: 16);

  static const TextStyle body2 = TextStyle(fontSize: 14);

  static const TextStyle overline = TextStyle(fontSize: 10);
}
