import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

enum OrderSearchTokenKind { none, physicalDevice, serviceOrder, general }

class ParsedOrderSearchToken {
  final OrderSearchTokenKind kind;
  final String normalizedLabel;
  final int? numericId;

  const ParsedOrderSearchToken({
    required this.kind,
    required this.normalizedLabel,
    this.numericId,
  });

  factory ParsedOrderSearchToken.parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const ParsedOrderSearchToken(
        kind: OrderSearchTokenKind.none,
        normalizedLabel: '',
      );
    }

    final apMatch = RegExp(
      r'^ap[-\s]?(\d+)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (apMatch != null) {
      final code = int.tryParse(apMatch.group(1)!);
      if (code != null) {
        final padded = code.toString().padLeft(4, '0');
        return ParsedOrderSearchToken(
          kind: OrderSearchTokenKind.physicalDevice,
          normalizedLabel: 'AP-$padded',
          numericId: code,
        );
      }
    }

    final osMatch = RegExp(
      r'^(?:os[-\s]?|#)(\d+)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (osMatch != null) {
      final number = int.tryParse(osMatch.group(1)!);
      if (number != null) {
        final padded = number.toString().padLeft(4, '0');
        return ParsedOrderSearchToken(
          kind: OrderSearchTokenKind.serviceOrder,
          normalizedLabel: 'OS-$padded',
          numericId: number,
        );
      }
    }

    if (RegExp(r'^\d+$').hasMatch(trimmed)) {
      final number = int.tryParse(trimmed);
      if (number != null) {
        final padded = number.toString().padLeft(4, '0');
        return ParsedOrderSearchToken(
          kind: OrderSearchTokenKind.serviceOrder,
          normalizedLabel: 'OS-$padded',
          numericId: number,
        );
      }
    }

    return ParsedOrderSearchToken(
      kind: OrderSearchTokenKind.general,
      normalizedLabel: trimmed,
    );
  }
}

class ServiceOrderListItemMock {
  final int orderNumber;
  final int deviceCode;
  final String? label;
  final String? serialNumber;
  final String type;
  final String brand;
  final String model;
  final List<String> colors;
  final String customerName;
  final String problem;
  final StatusEnum status;
  final bool hasUrgency;
  final bool hasRevision;
  final DateTime entryDate;
  final DateTime? departureDate;
  final Money budget;

  const ServiceOrderListItemMock({
    required this.orderNumber,
    required this.deviceCode,
    this.label,
    this.serialNumber,
    required this.type,
    required this.brand,
    required this.model,
    required this.colors,
    required this.customerName,
    required this.problem,
    required this.status,
    required this.hasUrgency,
    required this.hasRevision,
    required this.entryDate,
    this.departureDate,
    required this.budget,
  });

  String get formattedOrderCode =>
      'OS-${orderNumber.toString().padLeft(4, '0')}';

  String get formattedDeviceCode =>
      'AP-${deviceCode.toString().padLeft(4, '0')}';

  String get typeBrandModel => '$type $brand $model';
}

List<ServiceOrderListItemMock> buildServiceOrdersListMock() {
  return [
    ServiceOrderListItemMock(
      orderNumber: 1423,
      deviceCode: 482,
      label: 'Fita amarela no cabo',
      serialNumber: 'SN-BR948',
      type: 'Micro-ondas',
      brand: 'Brastemp',
      model: 'BMS45CR',
      colors: const ['Prata', 'Espelhado'],
      customerName: 'Maria Oliveira',
      problem: 'Não esquenta — verificar magnetron e diodo de alta tensão',
      status: StatusEnum.inProgress,
      hasUrgency: true,
      hasRevision: true,
      entryDate: DateTime(2026, 11, 20, 9, 15),
      budget: Money.fromReais(240),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1418,
      deviceCode: 812,
      label: 'Oficina Principal',
      serialNumber: 'MK-99210',
      type: 'Parafusadeira',
      brand: 'Makita',
      model: 'DF333D 12V',
      colors: const ['Azul', 'Preto'],
      customerName: 'Carlos Eduardo Santos',
      problem: 'Gatilho falhando em baixa rotação (retorno em garantia)',
      status: StatusEnum.waitingApproval,
      hasUrgency: false,
      hasRevision: true,
      entryDate: DateTime(2026, 11, 18, 14, 40),
      budget: Money.fromReais(110),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1412,
      deviceCode: 1305,
      label: 'Cozinha',
      type: 'Air Fryer',
      brand: 'Mondial',
      model: 'AFN-40-BI',
      colors: const ['Preto', 'Inox'],
      customerName: 'Ana Paula Ferreira',
      problem: 'Não liga após queda de energia — fusível térmico',
      status: StatusEnum.newDevice,
      hasUrgency: true,
      hasRevision: false,
      entryDate: DateTime(2026, 11, 24, 10, 5),
      budget: Money.fromReais(85),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1409,
      deviceCode: 640,
      serialNumber: 'NP-77412',
      type: 'Cafeteira',
      brand: 'Nespresso',
      model: 'Essenza Mini',
      colors: const ['Vermelho'],
      customerName: 'João Pedro Almeida',
      problem: 'Vazamento na bomba de pressão durante extração',
      status: StatusEnum.approved,
      hasUrgency: false,
      hasRevision: false,
      entryDate: DateTime(2026, 11, 15, 16, 20),
      budget: Money.fromReais(195),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1404,
      deviceCode: 1180,
      type: 'Aspirador Robô',
      brand: 'WAP',
      model: 'Robot W100',
      colors: const ['Preto'],
      customerName: 'Fernanda Costa',
      problem: 'Sensor antiqueda acusando erro contínuo no rodapé',
      status: StatusEnum.ready,
      hasUrgency: false,
      hasRevision: false,
      entryDate: DateTime(2026, 11, 10, 8, 50),
      budget: Money.fromReais(175),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1398,
      deviceCode: 2780,
      label: 'Obra Norte',
      type: 'Parafusadeira',
      brand: 'Makita',
      model: 'DF333D 12V',
      colors: const ['Azul', 'Preto'],
      customerName: 'Carlos Eduardo Santos',
      problem: 'Mandril com folga excessiva — orçamento recusado',
      status: StatusEnum.notApproved,
      hasUrgency: false,
      hasRevision: false,
      entryDate: DateTime(2026, 11, 6, 11, 30),
      budget: Money.fromReais(210),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1385,
      deviceCode: 2910,
      label: 'Edícula',
      serialNumber: 'MD-40182',
      type: 'Air Fryer',
      brand: 'Mondial',
      model: 'AFN-40-BI',
      colors: const ['Preto'],
      customerName: 'Ana Paula Ferreira',
      problem: 'Resistência em curto — revisão pós-troca do termostato',
      status: StatusEnum.inProgress,
      hasUrgency: false,
      hasRevision: true,
      entryDate: DateTime(2026, 11, 12, 15, 10),
      budget: Money.fromReais(140),
    ),
    ServiceOrderListItemMock(
      orderNumber: 1089,
      deviceCode: 482,
      label: 'Fita amarela no cabo',
      serialNumber: 'SN-BR948',
      type: 'Micro-ondas',
      brand: 'Brastemp',
      model: 'BMS45CR',
      colors: const ['Prata', 'Espelhado'],
      customerName: 'Maria Oliveira',
      problem: 'Teclado membrana sem resposta nas teclas numéricas',
      status: StatusEnum.delivered,
      hasUrgency: false,
      hasRevision: false,
      entryDate: DateTime(2026, 10, 2, 9, 45),
      departureDate: DateTime(2026, 10, 7, 17, 5),
      budget: Money.fromReais(135),
    ),
    ServiceOrderListItemMock(
      orderNumber: 812,
      deviceCode: 812,
      label: 'Oficina Principal',
      serialNumber: 'MK-99210',
      type: 'Parafusadeira',
      brand: 'Makita',
      model: 'DF333D 12V',
      colors: const ['Azul', 'Preto'],
      customerName: 'Carlos Eduardo Santos',
      problem: 'Troca preventiva de escovas de carvão e limpeza interna',
      status: StatusEnum.delivered,
      hasUrgency: false,
      hasRevision: false,
      entryDate: DateTime(2026, 9, 14, 13, 25),
      departureDate: DateTime(2026, 9, 18, 10, 40),
      budget: Money.fromReais(95),
    ),
    ServiceOrderListItemMock(
      orderNumber: 760,
      deviceCode: 510,
      type: 'Liquidificador',
      brand: 'Philips Walita',
      model: 'RI2240',
      colors: const ['Branco', 'Cinza'],
      customerName: 'Roberto Lima',
      problem: 'Motor queimado — cliente optou por descarte ecológico',
      status: StatusEnum.disposed,
      hasUrgency: false,
      hasRevision: false,
      entryDate: DateTime(2026, 8, 20, 16, 55),
      departureDate: DateTime(2026, 8, 29, 14, 0),
      budget: Money.fromReais(0),
    ),
  ];
}

/// Volume maior para a listagem paginada (rolagem infinita): replica as 10 OS
/// base em [rounds] lotes, com números e datas recuados, para simular o
/// carregamento por páginas que a API fará.
List<ServiceOrderListItemMock> buildServiceOrdersListPagedMock({
  int rounds = 5,
}) {
  final base = buildServiceOrdersListMock();
  return [
    ...base,
    for (var round = 1; round <= rounds; round++)
      for (final order in base)
        ServiceOrderListItemMock(
          orderNumber: order.orderNumber + round * 1000,
          deviceCode: order.deviceCode + round * 100,
          label: order.label,
          serialNumber: order.serialNumber == null
              ? null
              : '${order.serialNumber}-$round',
          type: order.type,
          brand: order.brand,
          model: order.model,
          colors: order.colors,
          customerName: order.customerName,
          problem: order.problem,
          status: order.status,
          hasUrgency: order.hasUrgency,
          hasRevision: order.hasRevision,
          entryDate: order.entryDate.subtract(Duration(days: 21 * round)),
          departureDate: order.departureDate?.subtract(
            Duration(days: 21 * round),
          ),
          budget: order.budget,
        ),
  ];
}
