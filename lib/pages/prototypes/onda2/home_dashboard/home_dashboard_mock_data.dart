import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';

/// Grupos das estatísticas da Home (D-16): Atenção / Em aberto / Encerradas.
enum ProtoStatGroup { attention, open, closed }

class ProtoDashboardStat {
  final String title;
  final int value;
  final int change;
  final IconData iconData;
  final Color iconColor;
  final Color backgroundIconColor;
  final String semanticsIdentifier;
  final String targetRoute;
  final String? subtitle;
  final String? tooltip;
  final ProtoStatGroup group;

  const ProtoDashboardStat({
    required this.title,
    required this.value,
    required this.change,
    required this.iconData,
    required this.iconColor,
    required this.backgroundIconColor,
    required this.semanticsIdentifier,
    required this.targetRoute,
    this.subtitle,
    this.tooltip,
    this.group = ProtoStatGroup.open,
  });
}

abstract final class HomeDashboardMockData {
  static const int pendingDuplicatesCount = 151;

  static final List<ProtoDashboardStat> stats = [
    ProtoDashboardStat(
      title: 'Em revisão',
      value: 4,
      change: 1,
      iconData: Icons.history,
      iconColor: Colors.deepPurple.shade700,
      backgroundIconColor: Colors.deepPurple.shade50,
      semanticsIdentifier: 'proto.homeDashboard.stats.revision',
      group: ProtoStatGroup.attention,
      targetRoute:
          '/prototypes/onda2/orders-list?onlyOpen=true&hasRevision=true',
      subtitle: 'Apenas OS em aberto',
      tooltip:
          'Conta somente OS em revisão ainda abertas (exclui Entregues e Descartadas).',
    ),
    ProtoDashboardStat(
      title: 'Urgentes',
      value: 3,
      change: 2,
      iconData: Icons.hourglass_bottom_outlined,
      iconColor: Colors.red.shade600,
      backgroundIconColor: Colors.red.shade50,
      semanticsIdentifier: 'proto.homeDashboard.stats.urgent',
      group: ProtoStatGroup.attention,
      targetRoute: '/prototypes/onda2/orders-list?hasUrgency=true',
    ),
    ProtoDashboardStat(
      title: 'Novo',
      value: 5,
      change: 3,
      iconData: Icons.new_releases_outlined,
      iconColor: Colors.green,
      backgroundIconColor: Colors.green.shade50,
      semanticsIdentifier: 'proto.homeDashboard.stats.new',
      targetRoute: '/prototypes/onda2/orders-list?status=NOVO',
    ),
    ProtoDashboardStat(
      title: 'Em Andamento',
      value: 12,
      change: 4,
      iconData: Icons.watch_later_outlined,
      iconColor: Colors.blue.shade600,
      backgroundIconColor: Colors.blue.shade50,
      semanticsIdentifier: 'proto.homeDashboard.stats.inProgress',
      targetRoute: '/prototypes/onda2/orders-list?status=EM_ANDAMENTO',
    ),
    ProtoDashboardStat(
      title: 'Aguardando aprovação',
      value: 6,
      change: 2,
      iconData: Icons.pending_actions_outlined,
      iconColor: Colors.yellow.shade800,
      backgroundIconColor: Colors.yellow.shade50,
      semanticsIdentifier: 'proto.homeDashboard.stats.waiting',
      targetRoute: '/prototypes/onda2/orders-list?status=AGUARDANDO',
    ),
    ProtoDashboardStat(
      title: 'Prontos para entrega',
      value: 4,
      change: 3,
      iconData: Icons.unarchive_outlined,
      iconColor: Colors.green,
      backgroundIconColor: Colors.green.shade50,
      semanticsIdentifier: 'proto.homeDashboard.stats.ready',
      targetRoute: '/prototypes/onda2/orders-list?status=PRONTO',
    ),
    ProtoDashboardStat(
      title: 'Entregues',
      value: 148,
      change: 19,
      iconData: Icons.local_shipping_outlined,
      iconColor: Colors.green,
      backgroundIconColor: Colors.green.shade50,
      semanticsIdentifier: 'proto.homeDashboard.stats.delivered',
      group: ProtoStatGroup.closed,
      targetRoute: '/prototypes/onda2/orders-list?status=ENTREGUE',
    ),
    ProtoDashboardStat(
      title: 'Descartados',
      value: 7,
      change: 1,
      iconData: Icons.delete_outline,
      iconColor: Colors.red.shade700,
      backgroundIconColor: Colors.red.shade50,
      semanticsIdentifier: 'proto.homeDashboard.stats.disposed',
      group: ProtoStatGroup.closed,
      targetRoute: '/prototypes/onda2/orders-list?status=DESCARTADO',
    ),
  ];

  static final List<ServiceOrderListItemMock> recentOrders = [
    ServiceOrderListItemMock(
      orderNumber: 1423,
      deviceCode: 482,
      label: 'Fita amarela no cabo',
      serialNumber: 'MK-2023-8841',
      type: 'Parafusadeira',
      brand: 'Makita',
      model: 'DHP484',
      colors: ['Azul', 'Preto'],
      customerName: 'Carlos Eduardo Silva',
      problem: 'Gatilho falhando em velocidade baixa',
      status: StatusEnum.inProgress,
      hasUrgency: true,
      hasRevision: false,
      entryDate: DateTime(2026, 11, 25),
      budget: const Money.fromCents(14000),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1421,
      deviceCode: 215,
      label: 'Copa Escritório',
      serialNumber: 'ELX-410029',
      type: 'Micro-ondas',
      brand: 'Electrolux',
      model: 'MEF41',
      colors: ['Branco', 'Prata'],
      customerName: 'Carlos Eduardo Silva',
      problem: 'Não aquece — revisão de capacitor',
      status: StatusEnum.ready,
      hasUrgency: false,
      hasRevision: true,
      entryDate: DateTime(2026, 11, 22),
      budget: const Money.fromCents(24500),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1419,
      deviceCode: 301,
      label: 'Obra Centro',
      serialNumber: 'BS-9910-A',
      type: 'Furadeira',
      brand: 'Bosch',
      model: 'GSB 13 RE',
      colors: ['Azul', 'Preto'],
      customerName: 'Construtora Silva & Filhos',
      problem: 'Rolamento do eixo com ruído metálico',
      status: StatusEnum.waitingApproval,
      hasUrgency: false,
      hasRevision: false,
      entryDate: DateTime(2026, 11, 20),
      budget: const Money.fromCents(21000),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1416,
      deviceCode: 190,
      label: 'Bancada 2',
      serialNumber: 'DW-4020-BR',
      type: 'Esmerilhadeira',
      brand: 'DeWalt',
      model: 'DWE4020',
      colors: ['Amarelo', 'Preto'],
      customerName: 'Metalúrgica Alves',
      problem: 'Troca de induzido e escovas',
      status: StatusEnum.newDevice,
      hasUrgency: true,
      hasRevision: false,
      entryDate: DateTime(2026, 11, 19),
      budget: const Money.fromCents(18500),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1412,
      deviceCode: 104,
      label: null,
      serialNumber: null,
      type: 'Lavadora Alta Pressão',
      brand: 'Karcher',
      model: 'K3',
      colors: ['Amarelo', 'Preto'],
      customerName: 'Mariana Costa',
      problem: 'Vazamento na bomba de pressão após entrega',
      status: StatusEnum.inProgress,
      hasUrgency: false,
      hasRevision: true,
      entryDate: DateTime(2026, 11, 18),
      budget: Money.zero,
    ),
    ServiceOrderListItemMock(
      orderNumber: 1408,
      deviceCode: 78,
      label: 'Cozinha Industrial',
      serialNumber: 'SK-0400-11',
      type: 'Liquidificador',
      brand: 'Skymsen',
      model: 'LS-04',
      colors: ['Prata', 'Preto'],
      customerName: 'Restaurante Sabor & Arte',
      problem: 'Acoplamento do copo desgastado',
      status: StatusEnum.delivered,
      hasUrgency: false,
      hasRevision: false,
      entryDate: DateTime(2026, 11, 14),
      departureDate: DateTime(2026, 11, 16),
      budget: const Money.fromCents(12000),
    ),
  ];
}
