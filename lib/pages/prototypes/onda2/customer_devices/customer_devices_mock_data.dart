import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

class ProtoCustomerPhone {
  final String name;
  final String number;
  final bool isMain;

  const ProtoCustomerPhone({
    required this.name,
    required this.number,
    required this.isMain,
  });

  ProtoCustomerPhone copyWith({String? name, String? number, bool? isMain}) {
    return ProtoCustomerPhone(
      name: name ?? this.name,
      number: number ?? this.number,
      isMain: isMain ?? this.isMain,
    );
  }
}

class ProtoCustomerProfile {
  final String name;
  final String cpf;
  final String email;
  final List<ProtoCustomerPhone> phones;

  const ProtoCustomerProfile({
    required this.name,
    required this.cpf,
    required this.email,
    required this.phones,
  });

  ProtoCustomerProfile copyWith({
    String? name,
    String? cpf,
    String? email,
    List<ProtoCustomerPhone>? phones,
  }) {
    return ProtoCustomerProfile(
      name: name ?? this.name,
      cpf: cpf ?? this.cpf,
      email: email ?? this.email,
      phones: phones ?? this.phones,
    );
  }
}

class ProtoServiceOrder {
  final int orderNumber;
  final String problem;
  final StatusEnum status;
  final DateTime entryDate;
  final DateTime? departureDate;
  final Money totalValue;
  final bool hasUrgency;
  final bool isRevision;
  final int warrantyDays;

  const ProtoServiceOrder({
    required this.orderNumber,
    required this.problem,
    required this.status,
    required this.entryDate,
    this.departureDate,
    required this.totalValue,
    this.hasUrgency = false,
    this.isRevision = false,
    this.warrantyDays = 90,
  });

  bool isWithinWarrantyAt(DateTime referenceDate) {
    if (status != StatusEnum.delivered ||
        departureDate == null ||
        warrantyDays <= 0) {
      return false;
    }
    final warrantyEnd = departureDate!.add(Duration(days: warrantyDays));
    return !referenceDate.isAfter(warrantyEnd);
  }
}

class ProtoPhysicalDevice {
  final String code;
  final String type;
  final String brand;
  final String model;
  final String colors;
  final String? label;
  final String? serialNumber;
  final String? physicalNotes;
  final List<ProtoServiceOrder> orders;

  const ProtoPhysicalDevice({
    required this.code,
    required this.type,
    required this.brand,
    required this.model,
    required this.colors,
    this.label,
    this.serialNumber,
    this.physicalNotes,
    required this.orders,
  });

  String get fullTitle => '$type $brand $model';

  String get modelSignature =>
      '${type.trim().toLowerCase()}|${brand.trim().toLowerCase()}|'
      '${model.trim().toLowerCase()}|${colors.trim().toLowerCase()}';

  List<ProtoServiceOrder> get sortedOrdersDesc {
    final copy = [...orders]
      ..sort((a, b) => b.entryDate.compareTo(a.entryDate));
    return copy;
  }

  ProtoServiceOrder? get latestOrder =>
      sortedOrdersDesc.isEmpty ? null : sortedOrdersDesc.first;

  bool get isDisposed =>
      orders.any((order) => order.status == StatusEnum.disposed);

  ProtoServiceOrder? get openOrder {
    for (final order in sortedOrdersDesc) {
      if (order.status != StatusEnum.delivered &&
          order.status != StatusEnum.disposed) {
        return order;
      }
    }
    return null;
  }

  bool get hasOpenOrder => openOrder != null;

  /// Última OS com status ENTREGUE (Decisão 13: garantia do aparelho vem
  /// exclusivamente da última OS entregue, e não de qualquer OS histórica).
  ProtoServiceOrder? get latestDeliveredOrder {
    final delivered =
        orders
            .where(
              (order) =>
                  order.status == StatusEnum.delivered &&
                  order.departureDate != null,
            )
            .toList()
          ..sort((a, b) {
            final byDeparture = b.departureDate!.compareTo(a.departureDate!);
            if (byDeparture != 0) return byDeparture;
            return b.entryDate.compareTo(a.entryDate);
          });
    return delivered.isEmpty ? null : delivered.first;
  }

  bool isWithinWarrantyAt(DateTime referenceDate) {
    return latestDeliveredOrder?.isWithinWarrantyAt(referenceDate) ?? false;
  }

  ProtoPhysicalDevice copyWith({
    String? code,
    String? type,
    String? brand,
    String? model,
    String? colors,
    String? label,
    String? serialNumber,
    String? physicalNotes,
    List<ProtoServiceOrder>? orders,
  }) {
    return ProtoPhysicalDevice(
      code: code ?? this.code,
      type: type ?? this.type,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      colors: colors ?? this.colors,
      label: label ?? this.label,
      serialNumber: serialNumber ?? this.serialNumber,
      physicalNotes: physicalNotes ?? this.physicalNotes,
      orders: orders ?? this.orders,
    );
  }
}

class ProtoDuplicateGroup {
  final String signature;
  final String title;
  final String colors;
  final List<ProtoPhysicalDevice> devices;

  const ProtoDuplicateGroup({
    required this.signature,
    required this.title,
    required this.colors,
    required this.devices,
  });
}

abstract final class CustomerDevicesMockData {
  static final DateTime referenceToday = DateTime(2026, 11, 27);

  static const ProtoCustomerProfile customer = ProtoCustomerProfile(
    name: 'Carlos Eduardo Silva (Construtora Silva)',
    cpf: '12345678909',
    email: 'carlos.eduardo@exemplo.com',
    phones: [
      ProtoCustomerPhone(
        name: 'Principal (WhatsApp)',
        number: '11987654321',
        isMain: true,
      ),
      ProtoCustomerPhone(
        name: 'Almoxarifado Obra',
        number: '1134567890',
        isMain: false,
      ),
    ],
  );

  static final List<ColorModel> availableColors = [
    ColorModel(idColor: 1, color: 'Azul'),
    ColorModel(idColor: 2, color: 'Preto'),
    ColorModel(idColor: 3, color: 'Branco'),
    ColorModel(idColor: 4, color: 'Prata'),
    ColorModel(idColor: 5, color: 'Vermelho'),
    ColorModel(idColor: 6, color: 'Amarelo'),
    ColorModel(idColor: 7, color: 'Cinza'),
    ColorModel(idColor: 8, color: 'Verde'),
    ColorModel(idColor: 9, color: 'Laranja'),
  ];

  static List<ProtoPhysicalDevice> initialDevices() {
    return [
      ProtoPhysicalDevice(
        code: 'AP-0482',
        type: 'Parafusadeira',
        brand: 'Makita',
        model: 'DHP484',
        colors: 'Azul/Preto',
        label: 'Parafusadeira Principal',
        serialNumber: 'MK-2023-8841',
        physicalNotes:
            'Mandril com leve folga; adesivo da construtora na base.',
        orders: [
          ProtoServiceOrder(
            orderNumber: 1412,
            problem: 'Troca de escovas de carvão e revisão do mandril',
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 10, 10, 9, 15),
            departureDate: DateTime(2026, 10, 15, 14, 40),
            totalValue: const Money.fromCents(18500),
          ),
          ProtoServiceOrder(
            orderNumber: 1290,
            problem: 'Bateria não segurava carga — limpeza de contatos',
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 5, 4, 10, 5),
            departureDate: DateTime(2026, 5, 8, 16, 20),
            totalValue: const Money.fromCents(9500),
          ),
        ],
      ),
      ProtoPhysicalDevice(
        code: 'AP-0519',
        type: 'Parafusadeira',
        brand: 'Makita',
        model: 'DHP484',
        colors: 'Azul/Preto',
        label: 'Sem etiqueta',
        serialNumber: null,
        physicalNotes: 'Entrada rápida no balcão sem número de série anotado.',
        orders: [
          ProtoServiceOrder(
            orderNumber: 1498,
            problem: 'Gatilho falhando em velocidade baixa',
            status: StatusEnum.inProgress,
            entryDate: DateTime(2026, 11, 20, 8, 50),
            departureDate: null,
            totalValue: const Money.fromCents(14000),
            hasUrgency: true,
          ),
        ],
      ),
      ProtoPhysicalDevice(
        code: 'AP-0301',
        type: 'Furadeira',
        brand: 'Bosch',
        model: 'GSB 13 RE',
        colors: 'Azul/Preto',
        label: 'Obra Centro',
        serialNumber: 'BS-9910-A',
        physicalNotes: 'Fita vermelha no cabo de alimentação.',
        orders: [
          ProtoServiceOrder(
            orderNumber: 1502,
            problem: 'Rolamento do eixo fazendo ruído metálico',
            status: StatusEnum.waitingApproval,
            entryDate: DateTime(2026, 11, 18, 11, 30),
            departureDate: null,
            totalValue: const Money.fromCents(21000),
          ),
          ProtoServiceOrder(
            orderNumber: 1180,
            problem: 'Substituição do cabo elétrico partido',
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 3, 12, 15, 10),
            departureDate: DateTime(2026, 3, 15, 13, 45),
            totalValue: const Money.fromCents(7500),
          ),
        ],
      ),
      ProtoPhysicalDevice(
        code: 'AP-0302',
        type: 'Furadeira',
        brand: 'Bosch',
        model: 'GSB 13 RE',
        colors: 'Azul/Preto',
        label: 'Obra Sul',
        serialNumber: 'BS-9910-B',
        physicalNotes: 'Cabo com emenda isolada próximo ao plugue.',
        orders: [
          ProtoServiceOrder(
            orderNumber: 1504,
            problem: 'Motor sem força e cheiro de queimado no induzido',
            status: StatusEnum.inProgress,
            entryDate: DateTime(2026, 11, 19, 9, 15),
            departureDate: null,
            totalValue: const Money.fromCents(32000),
            hasUrgency: true,
          ),
        ],
      ),
      ProtoPhysicalDevice(
        code: 'AP-0215',
        type: 'Micro-ondas',
        brand: 'Electrolux',
        model: 'MEF41',
        colors: 'Branco/Prata',
        label: 'Copa Escritório',
        serialNumber: 'ELX-410029',
        physicalNotes: 'Cliente trouxe sem o prato giratório.',
        orders: [
          ProtoServiceOrder(
            orderNumber: 1350,
            problem: 'Não aquece — capacitor em curto',
            status: StatusEnum.ready,
            entryDate: DateTime(2026, 11, 22, 14, 40),
            departureDate: null,
            totalValue: const Money.fromCents(24500),
            isRevision: true,
          ),
        ],
      ),
      ProtoPhysicalDevice(
        code: 'AP-0195',
        type: 'Esmerilhadeira',
        brand: 'DeWalt',
        model: 'DWE4020',
        colors: 'Amarelo/Preto',
        label: 'Obra Antiga',
        serialNumber: 'DW-4020-118',
        physicalNotes: 'Carcaça trincada; cliente autorizou descarte.',
        orders: [
          ProtoServiceOrder(
            orderNumber: 1120,
            problem: 'Induzido queimado sem viabilidade de reparo',
            status: StatusEnum.disposed,
            entryDate: DateTime(2026, 6, 4, 10, 0),
            departureDate: DateTime(2026, 6, 18, 16, 0),
            totalValue: Money.zero,
            warrantyDays: 0,
          ),
        ],
      ),
    ];
  }

  /// Agrupa aparelhos com mesmo tipo/marca/modelo/cores que NÃO tiveram
  /// sobreposição de datas na oficina.
  static List<ProtoDuplicateGroup> detectPossibleDuplicates(
    List<ProtoPhysicalDevice> devices,
  ) {
    final bySignature = <String, List<ProtoPhysicalDevice>>{};
    for (final device in devices) {
      bySignature.putIfAbsent(device.modelSignature, () => []).add(device);
    }

    final groups = <ProtoDuplicateGroup>[];
    for (final entry in bySignature.entries) {
      if (entry.value.length < 2) continue;
      if (!_hasAnyDateOverlap(entry.value)) {
        final first = entry.value.first;
        groups.add(
          ProtoDuplicateGroup(
            signature: entry.key,
            title: first.fullTitle,
            colors: first.colors,
            devices: entry.value,
          ),
        );
      }
    }
    return groups;
  }

  static bool _hasAnyDateOverlap(List<ProtoPhysicalDevice> group) {
    for (var i = 0; i < group.length; i++) {
      for (var j = i + 1; j < group.length; j++) {
        if (_devicesOverlap(group[i], group[j])) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _devicesOverlap(ProtoPhysicalDevice a, ProtoPhysicalDevice b) {
    for (final orderA in a.orders) {
      final endA = orderA.departureDate ?? referenceToday;
      for (final orderB in b.orders) {
        final endB = orderB.departureDate ?? referenceToday;
        final overlaps =
            !orderA.entryDate.isAfter(endB) && !orderB.entryDate.isAfter(endA);
        if (overlaps) return true;
      }
    }
    return false;
  }
}
