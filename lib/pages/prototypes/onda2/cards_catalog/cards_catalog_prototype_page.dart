import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/cards_catalog/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/widgets/physical_device_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/widgets/duplicate_group_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/models/new_order_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/other_devices_tab_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/widgets/onda2_prototype_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_header_row.dart';

/// Catálogo dos cards de Aparelho e de OS usados nos protótipos da Onda 2,
/// renderizados com os widgets reais, para escolher o padrão de cada grupo.
class CardsCatalogPrototypePage extends StatefulWidget {
  static const String route = 'prototypes_onda2_cards_catalog';

  const CardsCatalogPrototypePage({super.key});

  @override
  State<CardsCatalogPrototypePage> createState() =>
      _CardsCatalogPrototypePageState();
}

class _CardsCatalogPrototypePageState extends State<CardsCatalogPrototypePage> {
  // Padrões já decididos (D-13).
  final Map<_CardGroup, String> _chosen = {
    _CardGroup.device: 'A1',
    _CardGroup.order: 'V2',
    _CardGroup.orderCompact: 'C3',
  };

  void _choose(_CardGroup group, String id) {
    setState(() {
      if (_chosen[group] == id) {
        _chosen.remove(group);
      } else {
        _chosen[group] = id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = _buildEntries();

    return Onda2PrototypeScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                const _CatalogHeader(),
                _ChoiceSummary(chosen: _chosen),
                const _InconsistenciesCard(),
                for (final group in _CardGroup.values) ...[
                  _GroupTitle(group: group),
                  for (final entry in entries.where((e) => e.group == group))
                    _CatalogEntryCard(
                      entry: entry,
                      isChosen: _chosen[group] == entry.id,
                      onChoose: () => _choose(group, entry.id),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _CardGroup {
  device(
    title: 'Cards de Aparelho',
    subtitle:
        'Cards que representam um aparelho físico (AP-XXXX), com ou sem as OS dentro.',
  ),
  order(
    title: 'Cards de OS',
    subtitle:
        'Cards e linhas que representam uma ordem de serviço, soltos ou dentro de um card de aparelho.',
  ),
  orderCompact(
    title: 'Card de OS compacto ("Última OS")',
    subtitle:
        'Versão menor do padrão V2 para a caixa "Última OS" dentro dos cards de aparelho (A1, A3, A4).',
  );

  final String title;
  final String subtitle;

  const _CardGroup({required this.title, required this.subtitle});
}

class _CatalogEntry {
  final String id;
  final _CardGroup group;
  final String name;
  final String source;
  final List<String> usedIn;
  final List<String> notes;
  final Widget sample;

  const _CatalogEntry({
    required this.id,
    required this.group,
    required this.name,
    required this.source,
    required this.usedIn,
    required this.notes,
    required this.sample,
  });
}

List<_CatalogEntry> _buildEntries() {
  final referenceDate = CustomerDevicesMockData.referenceToday;
  final customerDevice = CustomerDevicesMockData.initialDevices().first;
  final details = OrderDetailsMockFactory.buildScenario(
    OrderScenario.openRevision,
  );
  final newOrderDevice = NewOrderMockData.devices.first;
  final duplicateGroup = buildDuplicateMergeMockGroups().first;
  final listOrders = buildServiceOrdersListMock();
  // Três OS com status, urgência e revisão diferentes para as variações.
  final variationOrders = [listOrders[0], listOrders[1], listOrders[7]];
  void noop([Object? _]) {}

  return [
    // ---------------------------------------------------------------- Aparelho
    _CatalogEntry(
      id: 'A1',
      group: _CardGroup.device,
      name: 'Card de aparelho com OS (expansível)',
      source: 'customer_devices/widgets/physical_device_card.dart',
      usedIn: const [
        'Tela 3 · Ficha do Cliente — lista "Aparelhos do Cliente"',
      ],
      notes: const [
        'Mostra a "Última OS" no padrão C3 e, expandido, as OS no padrão V2.',
        'Título h3 com as cores entre parênteses; contador "N OS" em pill '
            'azul-acinzentado.',
        'Identificação no formato do A4 (ícone âmbar, "Identificação: …"), '
            'acima do nº de série.',
        'Ações no rodapé: Nova OS, Novo aparelho igual, Ver todas as OS.',
      ],
      sample: _ToggleSample(
        builder: (on, toggle) => PhysicalDeviceCard(
          device: customerDevice,
          isExpanded: on,
          referenceDate: referenceDate,
          onToggleExpand: toggle,
          onNewOrder: noop,
          onAddSimilar: noop,
        ),
      ),
    ),
    if (details.otherPhysicalDevices.isNotEmpty)
      _CatalogEntry(
        id: 'A3',
        group: _CardGroup.device,
        name: 'Card de outro aparelho do cliente',
        source: 'order_details/widgets/other_devices_tab_section.dart',
        usedIn: const ['Tela 2 · Detalhes da OS — aba "Outros aparelhos"'],
        notes: const [
          'Título h4 com cores entre parênteses (A1 usa h3).',
          'Série e contagem de OS como meta-texto com ícone.',
          '"Última OS" no padrão C3.',
        ],
        sample: OtherDeviceCard(
          device: details.otherPhysicalDevices.first,
          onTapOrder: noop,
        ),
      ),
    _CatalogEntry(
      id: 'A4',
      group: _CardGroup.device,
      name: 'Card de aparelho selecionável',
      source: 'new_order/widgets/device_step_section.dart',
      usedIn: const ['Tela 1 · Nova OS — passo 2 (escolha do aparelho)'],
      notes: const [
        'Selecionado: borda primary 1.5 e fundo primaryTint.',
        'Cores em chips quadrados (raio 6); "S/N:" em texto; '
            'Identificação com ícone âmbar.',
        '"Última OS" no padrão C3, sem toque (o card inteiro seleciona).',
      ],
      sample: _ToggleSample(
        builder: (on, toggle) => NewOrderDeviceCard(
          device: newOrderDevice,
          isSelected: on,
          onSelect: toggle,
          onClone: noop,
        ),
      ),
    ),
    _CatalogEntry(
      id: 'A5',
      group: _CardGroup.device,
      name: 'Card de candidato a duplicado',
      source: 'duplicates/widgets/duplicate_group_card.dart',
      usedIn: const [
        'Tela 6 · Unificação de Duplicados — dentro de cada grupo',
      ],
      notes: const [
        'Sem título do aparelho (o grupo mostra tipo/marca/modelo acima).',
        'Rádio "Destino" + checkbox "Absorver"; etiqueta e S/N em pills '
            'brancas.',
        'Lista as OS no padrão V2.',
      ],
      sample: _ToggleSample(
        builder: (on, toggle) => DuplicateDeviceCandidateCard(
          groupId: duplicateGroup.id,
          device: duplicateGroup.devices.first,
          isTarget: on,
          isAbsorbed: false,
          showAbsorbCheckbox: true,
          isInteractive: true,
          onSelectTarget: toggle,
          onToggleAbsorb: noop,
        ),
      ),
    ),
    // --------------------------------------------------------------------- OS
    _CatalogEntry(
      id: 'V2',
      group: _CardGroup.order,
      name: 'Faixa de status (padrão D-13)',
      source: 'cards_catalog/order_status_stripe_card.dart',
      usedIn: const [
        'Tela 5 · Listagens e Busca de OS — resultados (com aparelho e cliente)',
        'Tela 4 · Home — seção "OS Recentes" (com aparelho e cliente)',
        'Tela 3 · Ficha do Cliente — A1 expandido (sem linha de aparelho)',
        'Tela 2 · Detalhes da OS — aba "Histórico do aparelho" (expansível)',
        'Tela 6 · Unificação de Duplicados — dentro de A5',
      ],
      notes: const [
        'Substituiu O2, O3, O4 e O5 em todas as telas.',
        'Borda esquerda na cor do status; StatusPill e código no topo.',
        'Aparelho (badge + título + identificação) e cliente no meio.',
        'Rodapé com entrada e saída (data e hora) à esquerda e valor à direita.',
        'Escolhida entre 3 variações (compacto, faixa, cabeçalho tingido).',
      ],
      sample: Column(
        spacing: 10,
        children: [
          for (final o in variationOrders)
            OrderStatusStripeCard.fromListItem(
              order: o,
              semanticsId: 'proto.cardsCatalog.orderCard.${o.orderNumber}',
              onTap: noop,
            ),
        ],
      ),
    ),
    _CatalogEntry(
      id: 'C3',
      group: _CardGroup.orderCompact,
      name: 'Faixa reduzida (padrão D-13 compacto)',
      source: 'cards_catalog/order_status_stripe_card.dart',
      usedIn: const [
        'Tela 3 · Ficha do Cliente — "Última OS" dentro do A1',
        'Tela 2 · Detalhes da OS — "Última OS" dentro do A3',
        'Tela 1 · Nova OS — "Última OS" dentro do A4 (sem toque)',
      ],
      notes: const [
        'Mesma estrutura do V2, sem aparelho, cliente e divisor.',
        'Topo com "Última OS", StatusPill densa e código.',
        'Rodapé com entrada/saída (data e hora) e valor; chevron só quando '
            'é clicável.',
        'Escolhida entre 3 variações (faixa compacta, linha única, faixa '
            'reduzida).',
      ],
      sample: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          for (final order in customerDevice.sortedOrdersDesc.take(2))
            OrderStatusCompactCard(
              semanticsId:
                  'proto.cardsCatalog.compactOrder.${order.orderNumber}',
              orderNumber: order.orderNumber,
              status: order.status,
              problem: order.problem,
              entryDate: order.entryDate,
              departureDate: order.departureDate,
              value: order.totalValue,
              hasUrgency: order.hasUrgency,
              isRevision: order.isRevision,
              onTap: noop,
            ),
        ],
      ),
    ),
  ];
}

class _CatalogHeader extends StatelessWidget {
  const _CatalogHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        const Text('Catálogo de Cards', style: WsTextStyles.h2),
        Text(
          'Os cards de Aparelho e de OS que aparecem em listagens nos protótipos, renderizados com '
          'os widgets reais. Cada um mostra em qual tela aparece. Use '
          '"Escolher como padrão" para marcar o modelo de cada grupo; cards '
          'com ícone de toque alternam o estado (expandir, selecionar).',
          style: WsTextStyles.body2.copyWith(color: WsColors.textSecondary),
        ),
      ],
    );
  }
}

class _ChoiceSummary extends StatelessWidget {
  final Map<_CardGroup, String> chosen;

  const _ChoiceSummary({required this.chosen});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final group in _CardGroup.values)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: chosen[group] != null
                  ? WsColors.primaryTint
                  : WsColors.surface,
              borderRadius: BorderRadius.circular(WsRadius.pill),
              border: Border.all(
                color: chosen[group] != null
                    ? WsColors.primaryBorder
                    : WsColors.border,
              ),
            ),
            child: Text(
              '${group.title}: ${chosen[group] ?? 'nenhum escolhido'}',
              style: WsTextStyles.body2.copyWith(
                color: chosen[group] != null
                    ? WsColors.primaryDark
                    : WsColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _InconsistenciesCard extends StatelessWidget {
  const _InconsistenciesCard();

  static const _rows = [
    ('Código da OS', '"OS-NNNN" em todos (V2, C3)'),
    ('Título do aparelho', 'h3 (A1) · h4 (A3) · 15px w700 (A4) · ausente (A5)'),
    ('Cores', 'entre parênteses no título (A1, A3) · chips quadrados (A4)'),
    (
      'Etiqueta e série',
      'texto com ícone âmbar (A1, A4, V2) · pill cinza (A3) · pills brancas (A5)',
    ),
    ('Garantia', 'WsWarrantyBadge (A1, A3, A4) · selo verde (V2)'),
    ('Valor da OS', 'secondaryDark em todos (V2, C3)'),
    ('Superfície', 'WsCard (A1) · HoverableCard (A3, A4, A5, V2)'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.lg),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Text('Diferenças encontradas', style: WsTextStyles.h5),
          for (final (label, value) in _rows)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 160,
                  child: Text(
                    label,
                    style: WsTextStyles.body2.copyWith(
                      color: WsColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    style: WsTextStyles.body2.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  final _CardGroup group;

  const _GroupTitle({required this.group});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: WsSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(group.title, style: WsTextStyles.sectionTitle),
          Text(
            group.subtitle,
            style: WsTextStyles.body2.copyWith(color: WsColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CatalogEntryCard extends StatelessWidget {
  final _CatalogEntry entry;
  final bool isChosen;
  final VoidCallback onChoose;

  const _CatalogEntryCard({
    required this.entry,
    required this.isChosen,
    required this.onChoose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.lg),
        border: Border.all(
          color: isChosen ? WsColors.primary : WsColors.border,
          width: isChosen ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          WsHeaderRow(
            leading: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: WsColors.primaryTint,
                    borderRadius: BorderRadius.circular(WsRadius.sm),
                  ),
                  child: Text(
                    entry.id,
                    style: WsTextStyles.h5.copyWith(
                      color: WsColors.primaryDark,
                    ),
                  ),
                ),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(entry.name, style: WsTextStyles.h4),
                      Text(
                        entry.source,
                        style: WsTextStyles.caption.copyWith(
                          color: WsColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            trailing: Semantics(
              identifier: 'proto.cardsCatalog.choose.${entry.id}',
              child: isChosen
                  ? FilledButton.icon(
                      onPressed: onChoose,
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Padrão escolhido'),
                    )
                  : OutlinedButton(
                      onPressed: onChoose,
                      child: const Text('Escolher como padrão'),
                    ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final place in entry.usedIn)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: WsColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(WsRadius.pill),
                    border: Border.all(color: WsColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 14,
                        color: WsColors.textSecondary,
                      ),
                      Flexible(
                        child: Text(
                          place,
                          style: WsTextStyles.caption.copyWith(
                            color: WsColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: WsColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(WsRadius.md),
            ),
            child: entry.sample,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              for (final note in entry.notes)
                Text(
                  '• $note',
                  style: WsTextStyles.body2.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mantém um estado liga/desliga local para amostras interativas
/// (expandir, selecionar, marcar destino).
class _ToggleSample extends StatefulWidget {
  final Widget Function(bool on, VoidCallback toggle) builder;

  const _ToggleSample({required this.builder});

  @override
  State<_ToggleSample> createState() => _ToggleSampleState();
}

class _ToggleSampleState extends State<_ToggleSample> {
  bool _on = false;

  @override
  Widget build(BuildContext context) {
    return widget.builder(_on, () => setState(() => _on = !_on));
  }
}
