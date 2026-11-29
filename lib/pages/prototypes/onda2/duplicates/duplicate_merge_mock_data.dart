import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

enum DuplicateGroupResolution { pending, merged, skipped }

class DuplicateOrderMock {
  final int orderNumber;
  final DateTime entryDate;
  final DateTime? departureDate;
  final String problem;
  final Money budget;
  final StatusEnum status;

  const DuplicateOrderMock({
    required this.orderNumber,
    required this.entryDate,
    this.departureDate,
    required this.problem,
    required this.budget,
    required this.status,
  });
}

class DuplicateDeviceCandidateMock {
  final int deviceCode;
  final String? label;
  final String? serialNumber;
  final List<DuplicateOrderMock> orders;

  const DuplicateDeviceCandidateMock({
    required this.deviceCode,
    this.label,
    this.serialNumber,
    required this.orders,
  });

  String get formattedCode => 'AP-$deviceCode';
}

class DuplicateGroupMock {
  final String id;
  final String customerName;
  final String customerPhone;
  final String type;
  final String brand;
  final String model;
  final String colors;
  final bool nonOverlappingVisits;
  final List<DuplicateDeviceCandidateMock> devices;

  const DuplicateGroupMock({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.type,
    required this.brand,
    required this.model,
    required this.colors,
    required this.nonOverlappingVisits,
    required this.devices,
  });

  String get deviceSummary => '$type $brand $model · $colors';

  int get oldestDeviceCode {
    final sorted = [...devices]
      ..sort((a, b) => a.deviceCode.compareTo(b.deviceCode));
    return sorted.first.deviceCode;
  }
}

class DuplicateMergeSessionItem {
  final DuplicateGroupMock group;
  final DuplicateGroupResolution resolution;
  final int? targetDeviceCode;
  final Set<int> absorbedDeviceCodes;
  final String? lastMergeError;

  const DuplicateMergeSessionItem({
    required this.group,
    this.resolution = DuplicateGroupResolution.pending,
    this.targetDeviceCode,
    this.absorbedDeviceCodes = const {},
    this.lastMergeError,
  });

  DuplicateMergeSessionItem copyWith({
    DuplicateGroupResolution? resolution,
    int? targetDeviceCode,
    Set<int>? absorbedDeviceCodes,
    String? lastMergeError,
    bool clearError = false,
  }) {
    return DuplicateMergeSessionItem(
      group: group,
      resolution: resolution ?? this.resolution,
      targetDeviceCode: targetDeviceCode ?? this.targetDeviceCode,
      absorbedDeviceCodes: absorbedDeviceCodes ?? this.absorbedDeviceCodes,
      lastMergeError: clearError
          ? null
          : (lastMergeError ?? this.lastMergeError),
    );
  }
}

class DuplicateMergeValidationResult {
  final bool isValid;
  final int? statusCode;
  final String? errorMessage;

  const DuplicateMergeValidationResult.ok()
    : isValid = true,
      statusCode = null,
      errorMessage = null;

  const DuplicateMergeValidationResult.conflict(this.errorMessage)
    : isValid = false,
      statusCode = 409;
}

/// Valida regras de unificação (Decisão 11 / D2):
/// - Retorna 409 se houver sobreposição de datas entre OS dos aparelhos selecionados.
/// - Retorna 409 se houver OS DESCARTADO que não seja a última OS cronológica.
DuplicateMergeValidationResult validateDuplicateMergeSelection({
  required DuplicateGroupMock group,
  required int targetDeviceCode,
  required Set<int> absorbedDeviceCodes,
  DateTime? referenceDate,
}) {
  final now = referenceDate ?? DateTime(2026, 11, 27);
  final selectedCodes = {targetDeviceCode, ...absorbedDeviceCodes};
  final selectedDevices = group.devices
      .where((d) => selectedCodes.contains(d.deviceCode))
      .toList();

  for (var i = 0; i < selectedDevices.length; i++) {
    for (var j = i + 1; j < selectedDevices.length; j++) {
      final devA = selectedDevices[i];
      final devB = selectedDevices[j];
      for (final orderA in devA.orders) {
        final endA = orderA.departureDate ?? now;
        for (final orderB in devB.orders) {
          final endB = orderB.departureDate ?? now;
          final overlaps =
              !orderA.entryDate.isAfter(endB) &&
              !orderB.entryDate.isAfter(endA);
          if (overlaps) {
            return DuplicateMergeValidationResult.conflict(
              'Erro 409 (sobreposição): não é possível unificar '
              '${devA.formattedCode} (OS #${orderA.orderNumber}) com '
              '${devB.formattedCode} (OS #${orderB.orderNumber}) porque '
              'ambos estiveram na oficina no mesmo período.',
            );
          }
        }
      }
    }
  }

  final allOrders = selectedDevices.expand((d) => d.orders).toList()
    ..sort((a, b) => a.entryDate.compareTo(b.entryDate));
  for (var i = 0; i < allOrders.length - 1; i++) {
    if (allOrders[i].status == StatusEnum.disposed) {
      return DuplicateMergeValidationResult.conflict(
        'Erro 409 (conflito de descarte): a OS #${allOrders[i].orderNumber} '
        'está marcada como DESCARTADO, mas há OS posterior '
        '(#${allOrders.last.orderNumber}) no conjunto selecionado.',
      );
    }
  }

  return const DuplicateMergeValidationResult.ok();
}

List<DuplicateGroupMock> buildDuplicateMergeMockGroups() {
  return [
    DuplicateGroupMock(
      id: 'GRP-001',
      customerName: 'Maria Oliveira',
      customerPhone: '(11) 98765-4321',
      type: 'Micro-ondas',
      brand: 'Brastemp',
      model: 'BMS45CR',
      colors: 'Prata / Espelhado',
      nonOverlappingVisits: true,
      devices: [
        DuplicateDeviceCandidateMock(
          deviceCode: 1020,
          orders: [
            DuplicateOrderMock(
              orderNumber: 1020,
              entryDate: DateTime(2025, 1, 10),
              departureDate: DateTime(2025, 1, 15),
              problem: 'Não esquenta — troca do magnetron',
              budget: Money.fromReais(250),
              status: StatusEnum.delivered,
            ),
          ],
        ),
        DuplicateDeviceCandidateMock(
          deviceCode: 3450,
          orders: [
            DuplicateOrderMock(
              orderNumber: 3450,
              entryDate: DateTime(2026, 8, 12),
              departureDate: DateTime(2026, 8, 18),
              problem: 'Teclado não responde — troca da membrana',
              budget: Money.fromReais(120),
              status: StatusEnum.ready,
            ),
          ],
        ),
      ],
    ),
    DuplicateGroupMock(
      id: 'GRP-002',
      customerName: 'Carlos Eduardo Santos',
      customerPhone: '(11) 99123-8877',
      type: 'Parafusadeira',
      brand: 'Makita',
      model: 'DF333D 12V',
      colors: 'Azul / Preto',
      nonOverlappingVisits: true,
      devices: [
        DuplicateDeviceCandidateMock(
          deviceCode: 812,
          label: 'Oficina Principal',
          serialNumber: 'MK-99210',
          orders: [
            DuplicateOrderMock(
              orderNumber: 812,
              entryDate: DateTime(2025, 3, 4),
              departureDate: DateTime(2025, 3, 9),
              problem: 'Mandril travando sob carga',
              budget: Money.fromReais(145),
              status: StatusEnum.delivered,
            ),
            DuplicateOrderMock(
              orderNumber: 1503,
              entryDate: DateTime(2025, 11, 19),
              departureDate: DateTime(2025, 11, 24),
              problem: 'Troca de escovas de carvão',
              budget: Money.fromReais(95),
              status: StatusEnum.delivered,
            ),
          ],
        ),
        DuplicateDeviceCandidateMock(
          deviceCode: 1944,
          orders: [
            DuplicateOrderMock(
              orderNumber: 1944,
              entryDate: DateTime(2026, 2, 14),
              departureDate: DateTime(2026, 2, 20),
              problem: 'Bateria não segura carga — revisão conector',
              budget: Money.fromReais(110),
              status: StatusEnum.delivered,
            ),
          ],
        ),
        DuplicateDeviceCandidateMock(
          deviceCode: 2780,
          label: 'Obra Norte',
          orders: [
            DuplicateOrderMock(
              orderNumber: 2780,
              entryDate: DateTime(2026, 7, 22),
              problem: 'Gatilho com mau contato intermitente',
              budget: Money.fromReais(160),
              status: StatusEnum.inProgress,
            ),
          ],
        ),
      ],
    ),
    DuplicateGroupMock(
      id: 'GRP-003',
      customerName: 'Ana Paula Ferreira',
      customerPhone: '(11) 97654-1100',
      type: 'Air Fryer',
      brand: 'Mondial',
      model: 'AFN-40-BI',
      colors: 'Preto / Inox',
      nonOverlappingVisits: true,
      devices: [
        DuplicateDeviceCandidateMock(
          deviceCode: 1305,
          label: 'Cozinha',
          orders: [
            DuplicateOrderMock(
              orderNumber: 1305,
              entryDate: DateTime(2025, 4, 8),
              departureDate: DateTime(2025, 4, 12),
              problem: 'Não liga — fusível térmico queimado',
              budget: Money.fromReais(85),
              status: StatusEnum.delivered,
            ),
          ],
        ),
        DuplicateDeviceCandidateMock(
          deviceCode: 2910,
          label: 'Edícula',
          serialNumber: 'MD-40182',
          orders: [
            DuplicateOrderMock(
              orderNumber: 2910,
              entryDate: DateTime(2026, 9, 2),
              problem: 'Resistência não aquece',
              budget: Money.fromReais(140),
              status: StatusEnum.waitingApproval,
            ),
          ],
        ),
      ],
    ),
    DuplicateGroupMock(
      id: 'GRP-004',
      customerName: 'João Pedro Almeida',
      customerPhone: '(11) 98444-3322',
      type: 'Cafeteira',
      brand: 'Nespresso',
      model: 'Essenza Mini',
      colors: 'Vermelho',
      nonOverlappingVisits: true,
      devices: [
        DuplicateDeviceCandidateMock(
          deviceCode: 640,
          orders: [
            DuplicateOrderMock(
              orderNumber: 640,
              entryDate: DateTime(2024, 12, 3),
              departureDate: DateTime(2024, 12, 10),
              problem: 'Vazamento na bomba de pressão',
              budget: Money.fromReais(190),
              status: StatusEnum.delivered,
            ),
          ],
        ),
        DuplicateDeviceCandidateMock(
          deviceCode: 2109,
          orders: [
            DuplicateOrderMock(
              orderNumber: 2109,
              entryDate: DateTime(2026, 5, 18),
              departureDate: DateTime(2026, 5, 21),
              problem: 'Descalcificação e limpeza de bico',
              budget: Money.fromReais(90),
              status: StatusEnum.delivered,
            ),
          ],
        ),
      ],
    ),
    DuplicateGroupMock(
      id: 'GRP-005',
      customerName: 'Fernanda Costa',
      customerPhone: '(11) 99555-7744',
      type: 'Aspirador Robô',
      brand: 'WAP',
      model: 'Robot W100',
      colors: 'Preto',
      nonOverlappingVisits: true,
      devices: [
        DuplicateDeviceCandidateMock(
          deviceCode: 1180,
          orders: [
            DuplicateOrderMock(
              orderNumber: 1180,
              entryDate: DateTime(2025, 6, 11),
              departureDate: DateTime(2025, 6, 17),
              problem: 'Roda esquerda travada',
              budget: Money.fromReais(130),
              status: StatusEnum.delivered,
            ),
          ],
        ),
        DuplicateDeviceCandidateMock(
          deviceCode: 3112,
          orders: [
            DuplicateOrderMock(
              orderNumber: 3112,
              entryDate: DateTime(2026, 10, 5),
              problem: 'Sensor antiqueda acusando erro contínuo',
              budget: Money.fromReais(175),
              status: StatusEnum.approved,
            ),
          ],
        ),
      ],
    ),
    DuplicateGroupMock(
      id: 'GRP-006',
      customerName: 'Roberto Mendes',
      customerPhone: '(11) 98222-6611',
      type: 'Furadeira',
      brand: 'Bosch',
      model: 'GSB 13 RE',
      colors: 'Azul / Preto',
      nonOverlappingVisits: false,
      devices: [
        DuplicateDeviceCandidateMock(
          deviceCode: 3201,
          label: 'Obra Leste',
          orders: [
            DuplicateOrderMock(
              orderNumber: 3201,
              entryDate: DateTime(2026, 11, 10),
              departureDate: DateTime(2026, 11, 20),
              problem: 'Troca de rolamento e mandril',
              budget: Money.fromReais(180),
              status: StatusEnum.delivered,
            ),
          ],
        ),
        DuplicateDeviceCandidateMock(
          deviceCode: 3202,
          label: 'Obra Oeste',
          orders: [
            DuplicateOrderMock(
              orderNumber: 3202,
              entryDate: DateTime(2026, 11, 15),
              problem: 'Cabo partido e revisão geral',
              budget: Money.fromReais(120),
              status: StatusEnum.inProgress,
            ),
          ],
        ),
      ],
    ),
  ];
}
