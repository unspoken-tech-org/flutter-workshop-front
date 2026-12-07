import 'package:flutter/widgets.dart';

/// Papéis tipográficos do Design System.
///
/// Escala e pesos escolhidos por variação em 27/11 (PLANO_DESIGN_SYSTEM,
/// Princípio 0) e ampliados pela Opção B (alta legibilidade, WORKS-54):
/// escala maior em todos os papéis e títulos em `w700`, com `height` próprio
/// por papel. As cores vêm do tema.
abstract final class WsTextStyles {
  // ---------------------------------------------------------------------------
  // Papéis (vocabulário único do app).
  // ---------------------------------------------------------------------------

  /// Título da página (cabeçalho principal).
  static const TextStyle pageTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.5,
  );

  /// Título de seção dentro da página.
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.3,
  );

  /// Título de card, linha de lista ou bloco.
  static const TextStyle cardTitle = TextStyle(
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
    fontSize: 24,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h3 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h4 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h5 = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle h6 = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle subtitle1 = TextStyle(fontSize: 16);

  static const TextStyle subtitle2 = TextStyle(fontSize: 14);

  static const TextStyle body1 = TextStyle(fontSize: 16);

  static const TextStyle body2 = TextStyle(fontSize: 14);

  static const TextStyle overline = TextStyle(fontSize: 10);
}
