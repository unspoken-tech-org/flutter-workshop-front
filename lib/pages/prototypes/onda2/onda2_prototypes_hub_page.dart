import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/widgets/onda2_prototype_scaffold.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';

class Onda2PrototypesHubPage extends StatelessWidget {
  static const String route = 'proto-onda2-hub';

  const Onda2PrototypesHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = [
      _PrototypeCardData(
        semanticsId: 'proto.hub.newOrder',
        badge: 'Tela 1',
        title: 'Nova Ordem de Serviço',
        subtitle:
            'Fluxo de balcão em 3 passos com atalho AP-XXXX, seleção de aparelho físico e "+ Outro aparelho igual".',
        icon: Icons.add_box_outlined,
        accentColor: WsColors.primary,
        onTap: () => WsNavigator.pushOnda2NewOrder(context),
      ),
      _PrototypeCardData(
        semanticsId: 'proto.hub.orderDetails',
        badge: 'Tela 2',
        title: 'Detalhes da OS',
        subtitle:
            '4 cenários interativos, reclassificação de revisão, janela de 4h para desfazer encerramento e 3 abas.',
        icon: Icons.assignment_outlined,
        accentColor: const Color(0xFF059669),
        onTap: () => WsNavigator.pushOnda2OrderDetails(context),
      ),
      _PrototypeCardData(
        semanticsId: 'proto.hub.customerDevices',
        badge: 'Tela 3',
        title: 'Ficha do Cliente por Aparelho',
        subtitle:
            'Aparelhos físicos do cliente, detecção de duplicados sem sobreposição de datas e unificação.',
        icon: Icons.devices_other_outlined,
        accentColor: const Color(0xFFD97706),
        onTap: () => WsNavigator.pushOnda2CustomerDevices(context),
      ),
      _PrototypeCardData(
        semanticsId: 'proto.hub.homeDashboard',
        badge: 'Tela 4',
        title: 'Home / Dashboard',
        subtitle:
            'Estatísticas operacionais (Em revisão restrito a OS abertas), banner de duplicados e OS recentes.',
        icon: Icons.dashboard_outlined,
        accentColor: const Color(0xFF0891B2),
        onTap: () => WsNavigator.pushOnda2HomeDashboard(context),
      ),
      _PrototypeCardData(
        semanticsId: 'proto.hub.ordersList',
        badge: 'Tela 5',
        title: 'Listagens e Busca de OS',
        subtitle:
            'Busca unificada (AP-XXXX, OS-XXXX, label, serial) e filtros combináveis por status, revisão e urgência.',
        icon: Icons.list_alt_outlined,
        accentColor: const Color(0xFFDC2626),
        onTap: () => WsNavigator.pushOnda2OrdersList(context),
      ),
      _PrototypeCardData(
        semanticsId: 'proto.hub.duplicates',
        badge: 'Tela 6',
        title: 'Unificação de Duplicados',
        subtitle:
            'Tela temporária de revisão pós-migração com comparação de OS lado a lado e resolução em lote.',
        icon: Icons.merge_type_outlined,
        accentColor: const Color(0xFF7C3AED),
        onTap: () => WsNavigator.pushOnda2Duplicates(context),
      ),
      _PrototypeCardData(
        semanticsId: 'proto.hub.customersList',
        badge: 'Tela 7',
        title: 'Listagem de Clientes',
        subtitle:
            'Busca por nome/CPF/telefone/AP-XXXX, filtros Onda 2, cadastro rápido e acesso à ficha do cliente.',
        icon: Icons.people_outline,
        accentColor: const Color(0xFF0D9488),
        onTap: () => WsNavigator.pushOnda2CustomersList(context),
      ),
      _PrototypeCardData(
        semanticsId: 'proto.hub.cardsCatalog',
        badge: 'Catálogo',
        title: 'Catálogo de Cards',
        subtitle:
            'Todos os cards de Aparelho e de OS lado a lado, com a tela onde cada um aparece, para escolher o padrão.',
        icon: Icons.view_agenda_outlined,
        accentColor: const Color(0xFF475569),
        onTap: () => WsNavigator.pushOnda2CardsCatalog(context),
      ),
      _PrototypeCardData(
        semanticsId: 'proto.hub.navigationShell',
        badge: 'Navegação',
        title: 'Opções de Menu / Navegação',
        subtitle:
            'Comparação interativa das 4 opções de navegação (Adaptativa, Top Bar, Rail Compacto e Sidebar + Configurações) com a Tela 4.',
        icon: Icons.menu_open_rounded,
        accentColor: const Color(0xFF4F46E5),
        onTap: () => WsNavigator.pushOnda2NavigationShell(context),
      ),
    ];

    return Onda2PrototypeScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Protótipos — Onda 2',
                  style: WsTextStyles.h1.copyWith(color: WsColors.textPrimary),
                ),
                const SizedBox(height: 8),
                Text(
                  'Telas interativas com dados fictícios para validação de fluxo e reuso na W2-F1.',
                  style: WsTextStyles.subtitle2.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 720 ? 2 : 1;
                    const spacing = 16.0;
                    final cardWidth =
                        (constraints.maxWidth - (columns - 1) * spacing) /
                        columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final item in cards)
                          SizedBox(
                            width: cardWidth,
                            child: _PrototypeCard(data: item),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrototypeCardData {
  final String semanticsId;
  final String badge;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _PrototypeCardData({
    required this.semanticsId,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });
}

class _PrototypeCard extends StatelessWidget {
  final _PrototypeCardData data;

  const _PrototypeCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: data.semanticsId,
      button: true,
      label: '${data.badge} - ${data.title}',
      child: HoverableCard(
        onTap: data.onTap,
        padding: const EdgeInsets.all(20),
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: const BorderSide(color: WsColors.border),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: data.accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(data.icon, color: data.accentColor, size: 24),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: data.accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    data.badge,
                    style: WsTextStyles.h6.copyWith(color: data.accentColor),
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: WsColors.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              data.title,
              style: WsTextStyles.h3.copyWith(color: WsColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              data.subtitle,
              style: WsTextStyles.subtitle2.copyWith(
                color: WsColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
