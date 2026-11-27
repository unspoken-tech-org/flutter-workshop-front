import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';

/// Variações em aberto do Design System, lado a lado, para o usuário escolher
/// (PLANO_DESIGN_SYSTEM, Princípio 0). As descartadas são apagadas depois.
class DesignSystemVariationsPage extends StatelessWidget {
  static const String route = 'proto-onda2-design-system';

  const DesignSystemVariationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WsScaffold(
      backgroundColor: WsColors.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(WsSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Variações do Design System',
                  style: WsTextStyles.pageTitle.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
                const SizedBox(height: WsSpacing.sm),
                Text(
                  'Escolha uma opção por seção. As demais são apagadas e a '
                  'escolhida vira token em lib/core/design/.',
                  style: WsTextStyles.body.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
                const SizedBox(height: WsSpacing.xxl),
                _Section(
                  title: 'Escala tipográfica',
                  description:
                      'Tamanhos dos papéis: título da página · seção · card · '
                      'rótulo · texto · texto compacto · auxiliar · badge.',
                  tiles: [
                    for (final (i, scale) in _TypeScale.options.indexed)
                      _VariationTile(
                        semanticsId: 'proto.ds.type.${i + 1}',
                        label: 'Tipografia ${i + 1} — ${scale.name}',
                        spec: scale.spec,
                        child: _SampleScreen(scale: scale),
                      ),
                  ],
                ),
                _Section(
                  title: 'Peso dos títulos',
                  description:
                      'Título da página, de seção e de card com a '
                      'Tipografia 2.',
                  tiles: [
                    for (final (i, weight) in const [
                      FontWeight.w600,
                      FontWeight.w700,
                    ].indexed)
                      _VariationTile(
                        semanticsId: 'proto.ds.weight.${i + 1}',
                        label: 'Peso ${i + 1} — w${weight.value}',
                        spec: i == 0 ? 'semibold (atual)' : 'bold',
                        child: _SampleScreen(
                          scale: _TypeScale.standard.withTitleWeight(weight),
                        ),
                      ),
                  ],
                ),
                _Section(
                  title: 'Fundo da tela',
                  description:
                      'Cor do scaffold atrás dos cards; a perdedora sai de '
                      'WsColors.',
                  tiles: [
                    for (final (i, (name, color)) in const [
                      ('cinza atual', WsColors.background),
                      ('quase branco', WsColors.surfaceSubtle),
                    ].indexed)
                      _VariationTile(
                        semanticsId: 'proto.ds.background.${i + 1}',
                        label: 'Fundo ${i + 1} — $name',
                        spec: _hex(color),
                        child: _SampleScreen(
                          scale: _TypeScale.standard,
                          background: color,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _hex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}

class _TypeScale {
  final String name;
  final double pageTitle;
  final double sectionTitle;
  final double cardTitle;
  final double fieldLabel;
  final double body;
  final double bodySmall;
  final double caption;
  final double badge;
  final FontWeight titleWeight;

  const _TypeScale({
    required this.name,
    required this.pageTitle,
    required this.sectionTitle,
    required this.cardTitle,
    required this.fieldLabel,
    required this.body,
    required this.bodySmall,
    required this.caption,
    required this.badge,
    this.titleWeight = FontWeight.w600,
  });

  static const compact = _TypeScale(
    name: 'compacta',
    pageTitle: 22,
    sectionTitle: 16,
    cardTitle: 14,
    fieldLabel: 13,
    body: 13,
    bodySmall: 12,
    caption: 11,
    badge: 11,
  );

  /// Valores atuais de [WsTextStyles].
  static final standard = _TypeScale(
    name: 'padrão (atual)',
    pageTitle: WsTextStyles.pageTitle.fontSize!,
    sectionTitle: WsTextStyles.sectionTitle.fontSize!,
    cardTitle: WsTextStyles.cardTitle.fontSize!,
    fieldLabel: WsTextStyles.fieldLabel.fontSize!,
    body: WsTextStyles.body.fontSize!,
    bodySmall: WsTextStyles.bodySmall.fontSize!,
    caption: WsTextStyles.caption.fontSize!,
    badge: WsTextStyles.badge.fontSize!,
  );

  static const wide = _TypeScale(
    name: 'ampla',
    pageTitle: 26,
    sectionTitle: 20,
    cardTitle: 16,
    fieldLabel: 14,
    body: 15,
    bodySmall: 14,
    caption: 13,
    badge: 12,
  );

  static final options = [compact, standard, wide];

  String get spec {
    String f(double v) => v.toStringAsFixed(0);
    return [
      pageTitle,
      sectionTitle,
      cardTitle,
      fieldLabel,
      body,
      bodySmall,
      caption,
      badge,
    ].map(f).join(' · ');
  }

  _TypeScale withTitleWeight(FontWeight weight) => _TypeScale(
    name: name,
    pageTitle: pageTitle,
    sectionTitle: sectionTitle,
    cardTitle: cardTitle,
    fieldLabel: fieldLabel,
    body: body,
    bodySmall: bodySmall,
    caption: caption,
    badge: badge,
    titleWeight: weight,
  );

  TextStyle get pageTitleStyle => WsTextStyles.pageTitle.copyWith(
    fontSize: pageTitle,
    fontWeight: titleWeight,
    color: WsColors.textPrimary,
  );
  TextStyle get sectionTitleStyle => WsTextStyles.sectionTitle.copyWith(
    fontSize: sectionTitle,
    fontWeight: titleWeight,
    color: WsColors.textPrimary,
  );
  TextStyle get cardTitleStyle => WsTextStyles.cardTitle.copyWith(
    fontSize: cardTitle,
    fontWeight: titleWeight,
    color: WsColors.textPrimary,
  );
  TextStyle get fieldLabelStyle => WsTextStyles.fieldLabel.copyWith(
    fontSize: fieldLabel,
    color: WsColors.textSecondary,
  );
  TextStyle get bodyStyle =>
      WsTextStyles.body.copyWith(fontSize: body, color: WsColors.textPrimary);
  TextStyle get bodySmallStyle => WsTextStyles.bodySmall.copyWith(
    fontSize: bodySmall,
    color: WsColors.textPrimary,
  );
  TextStyle get captionStyle => WsTextStyles.caption.copyWith(
    fontSize: caption,
    color: WsColors.textSecondary,
  );
  TextStyle get badgeStyle => WsTextStyles.badge.copyWith(fontSize: badge);
}

class _Section extends StatelessWidget {
  final String title;
  final String description;
  final List<Widget> tiles;

  const _Section({
    required this.title,
    required this.description,
    required this.tiles,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: WsSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: WsTextStyles.sectionTitle.copyWith(
              color: WsColors.textPrimary,
            ),
          ),
          const SizedBox(height: WsSpacing.xs),
          Text(
            description,
            style: WsTextStyles.bodySmall.copyWith(
              color: WsColors.textSecondary,
            ),
          ),
          const SizedBox(height: WsSpacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = WsSpacing.lg;
              final columns = (constraints.maxWidth / 380).floor().clamp(
                1,
                tiles.length,
              );
              final width =
                  (constraints.maxWidth - (columns - 1) * gap) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final tile in tiles) SizedBox(width: width, child: tile),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _VariationTile extends StatelessWidget {
  final String semanticsId;
  final String label;
  final String spec;
  final Widget child;

  const _VariationTile({
    required this.semanticsId,
    required this.label,
    required this.spec,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsId,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: WsTextStyles.cardTitle.copyWith(color: WsColors.primary),
          ),
          Text(
            spec,
            style: WsTextStyles.caption.copyWith(color: WsColors.textSecondary),
          ),
          const SizedBox(height: WsSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(WsRadius.md),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: WsColors.border),
                borderRadius: BorderRadius.circular(WsRadius.md),
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Mini tela de OS com os papéis tipográficos e componentes do tema.
class _SampleScreen extends StatelessWidget {
  final _TypeScale scale;
  final Color background;

  const _SampleScreen({
    required this.scale,
    this.background = WsTheme.scaffoldBackground,
  });

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return Theme(
      data: WsTheme.light(scaffoldBackground: background),
      child: Container(
        color: background,
        padding: const EdgeInsets.all(WsSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('OS #1423', style: s.pageTitleStyle),
            Text('Aberta em 25/11/2026 · Balcão', style: s.captionStyle),
            const SizedBox(height: WsSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(WsSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Aparelho', style: s.sectionTitleStyle),
                    const SizedBox(height: WsSpacing.md),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Parafusadeira Makita DHP484',
                            style: s.cardTitleStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: WsSpacing.sm),
                        _WarrantyBadge(style: s.badgeStyle),
                      ],
                    ),
                    const SizedBox(height: WsSpacing.xs),
                    Text(
                      'Mandril com leve folga; adesivo da construtora na base.',
                      style: s.bodyStyle,
                    ),
                    const SizedBox(height: WsSpacing.xs),
                    Text('Nº de série: MK-2023-8841', style: s.bodySmallStyle),
                    const SizedBox(height: WsSpacing.lg),
                    Text('Problema relatado', style: s.fieldLabelStyle),
                    const SizedBox(height: WsSpacing.xs),
                    TextField(
                      style: s.bodyStyle,
                      decoration: InputDecoration(
                        hintText: 'Descreva o defeito',
                        hintStyle: s.bodyStyle.copyWith(
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: WsSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () {},
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: WsSpacing.sm),
                        FilledButton(
                          onPressed: () {},
                          child: const Text('Salvar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WarrantyBadge extends StatelessWidget {
  final TextStyle style;

  const _WarrantyBadge({required this.style});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WsSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: WsColors.warrantyBg,
        border: Border.all(color: WsColors.warrantyBorder),
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Text(
        'Dentro da garantia',
        style: style.copyWith(color: WsColors.warrantyText),
      ),
    );
  }
}
