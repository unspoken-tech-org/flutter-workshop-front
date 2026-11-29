import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';

class MockCustomer {
  final int id;
  final String name;
  final String phone;
  final List<({String name, String number})> secondaryPhones;
  final String? document;
  final String? notes;

  const MockCustomer({
    required this.id,
    required this.name,
    required this.phone,
    this.secondaryPhones = const [],
    this.document,
    this.notes,
  });
}

class MockLastOrderSummary {
  final int orderId;
  final StatusEnum status;
  final DateTime entryDate;
  final DateTime? departureDate;
  final int? warrantyDays;
  final String completedAgoLabel;
  final String serviceSummary;
  final Money totalValue;

  const MockLastOrderSummary({
    required this.orderId,
    this.status = StatusEnum.delivered,
    required this.entryDate,
    this.departureDate,
    this.warrantyDays,
    required this.completedAgoLabel,
    required this.serviceSummary,
    required this.totalValue,
  });

  DateTime? get warrantyExpiresAt {
    if (status != StatusEnum.delivered) return null;
    if (departureDate == null || warrantyDays == null || warrantyDays! <= 0) {
      return null;
    }
    return departureDate!.add(Duration(days: warrantyDays!));
  }

  bool get isWithinWarranty {
    final expiresAt = warrantyExpiresAt;
    if (expiresAt == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiryDay = DateTime(expiresAt.year, expiresAt.month, expiresAt.day);
    return !today.isAfter(expiryDay);
  }
}

class MockPhysicalDevice {
  final String apCode;
  final int customerId;
  final String type;
  final String brand;
  final String model;
  final List<String> colors;
  final String label;
  final String? serialNumber;
  final String physicalNotes;
  final bool inWarranty;
  final String? warrantyUntilLabel;
  final bool hasOpenOrder;
  final int? openOrderId;
  final bool disposed;
  final MockLastOrderSummary? lastOrder;
  final MockLastOrderSummary? lastDeliveredOrder;

  const MockPhysicalDevice({
    required this.apCode,
    required this.customerId,
    required this.type,
    required this.brand,
    required this.model,
    required this.colors,
    required this.label,
    this.serialNumber,
    required this.physicalNotes,
    required this.inWarranty,
    this.warrantyUntilLabel,
    this.hasOpenOrder = false,
    this.openOrderId,
    this.disposed = false,
    this.lastOrder,
    this.lastDeliveredOrder,
  });

  String get typeBrandModel => '$type $brand $model';

  bool get isBlockedForNewOrder => hasOpenOrder || disposed;

  MockLastOrderSummary? get effectiveLastDeliveredOrder {
    if (lastDeliveredOrder != null) return lastDeliveredOrder;
    if (lastOrder?.status == StatusEnum.delivered) return lastOrder;
    return null;
  }

  bool get hasPreviousDeliveredOrder => effectiveLastDeliveredOrder != null;

  bool get isOriginWithinWarranty =>
      effectiveLastDeliveredOrder?.isWithinWarranty ?? inWarranty;
}

class CustomerLookupMatch {
  final MockCustomer customer;
  final MockPhysicalDevice? matchedDevice;
  final int? matchedOrderId;

  const CustomerLookupMatch({
    required this.customer,
    this.matchedDevice,
    this.matchedOrderId,
  });
}

class NewDeviceDraft {
  String type;
  String brand;
  String model;
  List<String> colors;
  String label;
  String serialNumber;
  String physicalNotes;
  bool clonedFromExisting;
  String? sourceApCode;

  NewDeviceDraft({
    this.type = '',
    this.brand = '',
    this.model = '',
    List<String>? colors,
    this.label = '',
    this.serialNumber = '',
    this.physicalNotes = '',
    this.clonedFromExisting = false,
    this.sourceApCode,
  }) : colors = colors ?? <String>[];
}

class NewOrderMockData {
  static const List<String> deviceTypes = [
    'Furadeira de Impacto',
    'Parafusadeira',
    'Esmerilhadeira',
    'Martelete Perfurador',
    'Micro-ondas',
    'Lavadora de Alta Pressão',
    'Aspirador de Pó',
    'Liquidificador Industrial',
  ];

  static const List<String> deviceBrands = [
    'Makita',
    'Bosch',
    'DeWalt',
    'Kärcher',
    'Electrolux',
    'Brastemp',
    'Philco',
    'Black+Decker',
  ];

  static const List<String> availableColors = [
    'Azul Petróleo',
    'Amarelo',
    'Preto',
    'Vermelho',
    'Cinza',
    'Branco',
    'Verde',
    'Laranja',
  ];

  static final List<ColorModel> availableColorModels = [
    for (var i = 0; i < availableColors.length; i++)
      ColorModel(idColor: i + 1, color: availableColors[i]),
  ];

  static const List<String> registeredAccessories = [
    'Bateria',
    'Carregador',
    'Maleta',
    'Chave de mandril',
    'Empunhadura lateral',
    'Chave de pino',
    'Capa de proteção',
    'Prato giratório',
    'Suporte do prato',
    'Grade interna',
    'Mangueira de alta pressão',
    'Lança / Gatilho',
    'Bico leque',
    'Reservatório de detergente',
    'Mangueira flexível',
    'Tubo extensor',
    'Bocal de canto',
    'Saco coletor',
    'Copo inox',
    'Tampa dosadora',
    'Anel de vedação',
    'Cabo de força',
    'Manual do fabricante',
  ];

  static List<String> contextualAccessoriesForType(String deviceType) {
    switch (deviceType) {
      case 'Furadeira de Impacto':
      case 'Parafusadeira':
      case 'Martelete Perfurador':
        return const [
          'Bateria',
          'Carregador',
          'Maleta',
          'Chave de mandril',
          'Empunhadura lateral',
        ];
      case 'Esmerilhadeira':
        return const [
          'Chave de pino',
          'Empunhadura lateral',
          'Capa de proteção',
          'Maleta',
        ];
      case 'Micro-ondas':
        return const ['Prato giratório', 'Suporte do prato', 'Grade interna'];
      case 'Lavadora de Alta Pressão':
        return const [
          'Mangueira de alta pressão',
          'Lança / Gatilho',
          'Bico leque',
          'Reservatório de detergente',
        ];
      case 'Aspirador de Pó':
        return const [
          'Mangueira flexível',
          'Tubo extensor',
          'Bocal de canto',
          'Saco coletor',
        ];
      case 'Liquidificador Industrial':
        return const ['Copo inox', 'Tampa dosadora', 'Anel de vedação'];
      default:
        return const ['Cabo de força', 'Maleta', 'Manual do fabricante'];
    }
  }

  static const List<MockCustomer> customers = [
    MockCustomer(
      id: 101,
      name: 'Carlos Eduardo Silva',
      phone: '(11) 99842-1130',
      document: '312.458.900-12',
      notes: 'Cliente frequente — prefere contato por WhatsApp.',
    ),
    MockCustomer(
      id: 102,
      name: 'Construtora & Obras São Jorge Ltda',
      phone: '(11) 98210-4405',
      document: '18.420.991/0001-44',
      notes: 'Várias ferramentas iguais da equipe de obra.',
    ),
    MockCustomer(
      id: 103,
      name: 'Ana Paula Ferreira',
      phone: '(11) 97415-8821',
      document: '409.112.768-05',
    ),
  ];

  static final List<MockPhysicalDevice> devices = [
    MockPhysicalDevice(
      apCode: 'AP-0482',
      customerId: 101,
      type: 'Furadeira de Impacto',
      brand: 'Makita',
      model: 'HP1640',
      colors: ['Azul Petróleo', 'Preto'],
      label: 'Fita amarela no cabo',
      serialNumber: 'MK-2025-88412',
      physicalNotes: 'Carcaça com riscos leves na lateral e mandril oxidado.',
      inWarranty: true,
      warrantyUntilLabel: 'Garantia ativa (90 dias)',
      lastOrder: MockLastOrderSummary(
        orderId: 1042,
        entryDate: DateTime.now().subtract(const Duration(days: 44)),
        departureDate: DateTime.now().subtract(const Duration(days: 40)),
        warrantyDays: 90,
        completedAgoLabel: 'Entregue há 40 dias',
        serviceSummary: 'Troca de escovas de carvão e rolamento do induzido',
        totalValue: const Money.fromCents(18500),
      ),
    ),
    MockPhysicalDevice(
      apCode: 'AP-0315',
      customerId: 101,
      type: 'Lavadora de Alta Pressão',
      brand: 'Kärcher',
      model: 'K3 Force',
      colors: ['Amarelo', 'Preto'],
      label: 'Roda traseira direita riscada',
      serialNumber: 'KR-99301-A',
      physicalNotes: 'Sem tampa do reservatório de detergente.',
      inWarranty: false,
      lastOrder: MockLastOrderSummary(
        orderId: 918,
        entryDate: DateTime(2025, 4, 8, 9, 20),
        departureDate: DateTime(2025, 4, 12, 16, 30),
        warrantyDays: 90,
        completedAgoLabel: 'Entregue em 12/04/2025',
        serviceSummary: 'Substituição de vedações da bomba e válvula bypass',
        totalValue: const Money.fromCents(24000),
      ),
    ),
    MockPhysicalDevice(
      apCode: 'AP-0499',
      customerId: 101,
      type: 'Esmerilhadeira',
      brand: 'DeWalt',
      model: 'DWE4020',
      colors: ['Amarelo', 'Preto'],
      label: 'Obra galpão sul',
      serialNumber: 'DW-4020-118',
      physicalNotes: 'Sem empunhadura lateral.',
      inWarranty: false,
      hasOpenOrder: true,
      openOrderId: 1110,
      lastOrder: MockLastOrderSummary(
        orderId: 1110,
        status: StatusEnum.inProgress,
        entryDate: DateTime.now().subtract(const Duration(days: 3)),
        completedAgoLabel: 'Na oficina há 3 dias',
        serviceSummary: 'Interruptor travando ao desligar',
        totalValue: const Money.fromCents(12000),
      ),
    ),
    MockPhysicalDevice(
      apCode: 'AP-0190',
      customerId: 102,
      type: 'Martelete Perfurador',
      brand: 'Bosch',
      model: 'GBH 2-24 D',
      colors: ['Azul Petróleo', 'Preto', 'Vermelho'],
      label: 'Equipe 02 - Obra Centro',
      serialNumber: 'BS-77410-22',
      physicalNotes: 'Cabo com emenda isolada próxima ao plugue.',
      inWarranty: true,
      warrantyUntilLabel: 'Garantia ativa (90 dias)',
      lastOrder: MockLastOrderSummary(
        orderId: 1089,
        entryDate: DateTime.now().subtract(const Duration(days: 26)),
        departureDate: DateTime.now().subtract(const Duration(days: 22)),
        warrantyDays: 90,
        completedAgoLabel: 'Entregue há 22 dias',
        serviceSummary: 'Limpeza interna, graxa e troca de anel O-ring',
        totalValue: const Money.fromCents(16000),
      ),
    ),
    MockPhysicalDevice(
      apCode: 'AP-0191',
      customerId: 102,
      type: 'Martelete Perfurador',
      brand: 'Bosch',
      model: 'GBH 2-24 D',
      colors: ['Azul Petróleo', 'Preto', 'Vermelho'],
      label: 'Equipe 04 - Marcação verde',
      serialNumber: 'BS-77498-09',
      physicalNotes: 'Pequeno trincado na empunhadura auxiliar.',
      inWarranty: false,
      disposed: true,
      lastOrder: MockLastOrderSummary(
        orderId: 845,
        status: StatusEnum.disposed,
        entryDate: DateTime(2025, 2, 10, 9, 20),
        departureDate: DateTime(2025, 2, 14, 16, 30),
        completedAgoLabel: 'Descartado em 14/02/2025',
        serviceSummary:
            'Induzido queimado — orçamento não aprovado, descartado',
        totalValue: const Money.fromCents(0),
      ),
    ),
    MockPhysicalDevice(
      apCode: 'AP-0512',
      customerId: 103,
      type: 'Micro-ondas',
      brand: 'Electrolux',
      model: 'MEF41 31L',
      colors: ['Branco', 'Cinza'],
      label: 'Cozinha área gourmet',
      serialNumber: 'ELX-410092',
      physicalNotes: 'Puxador da porta levemente amarelado.',
      inWarranty: false,
      lastOrder: MockLastOrderSummary(
        orderId: 790,
        entryDate: DateTime(2025, 1, 3, 9, 20),
        departureDate: DateTime(2025, 1, 7, 16, 30),
        warrantyDays: null,
        completedAgoLabel: 'Entregue em 07/01/2025 (sem garantia)',
        serviceSummary: 'Troca de magnetron e capacitor de alta',
        totalValue: const Money.fromCents(29000),
      ),
    ),
  ];

  static MockCustomer? findCustomerById(
    int id, {
    List<MockCustomer>? sourceCustomers,
  }) {
    final list = sourceCustomers ?? customers;
    for (final customer in list) {
      if (customer.id == id) return customer;
    }
    return null;
  }

  static List<MockPhysicalDevice> devicesForCustomer(int customerId) {
    return devices.where((d) => d.customerId == customerId).toList();
  }

  static MockPhysicalDevice? findDeviceByApCode(String rawCode) {
    final token = ParsedOrderSearchToken.parse(rawCode);
    if (token.kind == OrderSearchTokenKind.physicalDevice &&
        token.numericId != null) {
      final padded = 'AP-${token.numericId.toString().padLeft(4, '0')}';
      for (final device in devices) {
        if (device.apCode.toUpperCase() == padded) return device;
      }
    }
    final normalized = rawCode.trim().toUpperCase();
    if (normalized.isEmpty) return null;
    for (final device in devices) {
      if (device.apCode.toUpperCase() == normalized) {
        return device;
      }
    }
    return null;
  }

  static MockPhysicalDevice? findDeviceByOrderId(int orderId) {
    for (final device in devices) {
      if (device.lastOrder?.orderId == orderId ||
          device.lastDeliveredOrder?.orderId == orderId ||
          device.openOrderId == orderId) {
        return device;
      }
    }
    return null;
  }

  /// Busca unificada do Passo 1 (B11 / D-6): simula `GET /v1/customers/lookup?q=`.
  /// Aceita código de aparelho (`AP-XXXX`), OS (`OS-XXXX`, `#NNNN` ou número)
  /// e dados do cliente (nome, telefone principal/secundário, CPF/CNPJ).
  static List<CustomerLookupMatch> lookupCustomers(
    String rawQuery, {
    List<MockCustomer>? sourceCustomers,
  }) {
    final list = sourceCustomers ?? customers;
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      return list.map((c) => CustomerLookupMatch(customer: c)).toList();
    }

    final token = ParsedOrderSearchToken.parse(trimmed);

    if (token.kind == OrderSearchTokenKind.physicalDevice) {
      final device = findDeviceByApCode(trimmed);
      if (device == null) return const [];
      final customer = findCustomerById(
        device.customerId,
        sourceCustomers: list,
      );
      if (customer == null) return const [];
      return [CustomerLookupMatch(customer: customer, matchedDevice: device)];
    }

    if (token.kind == OrderSearchTokenKind.serviceOrder &&
        token.numericId != null) {
      final isExplicitOrderPrefix = RegExp(
        r'^(?:os[-\s]?|#)',
        caseSensitive: false,
      ).hasMatch(trimmed);
      final matchedDevice = findDeviceByOrderId(token.numericId!);
      final results = <CustomerLookupMatch>[];
      final seenCustomerIds = <int>{};

      if (matchedDevice != null) {
        final customer = findCustomerById(
          matchedDevice.customerId,
          sourceCustomers: list,
        );
        if (customer != null) {
          seenCustomerIds.add(customer.id);
          results.add(
            CustomerLookupMatch(
              customer: customer,
              matchedDevice: matchedDevice,
              matchedOrderId: token.numericId,
            ),
          );
        }
      }

      if (!isExplicitOrderPrefix) {
        final digits = BrFormat.digitsOnly(trimmed);
        for (final customer in list) {
          if (seenCustomerIds.contains(customer.id)) continue;
          if (_customerMatchesDigits(customer, digits)) {
            seenCustomerIds.add(customer.id);
            results.add(CustomerLookupMatch(customer: customer));
          }
        }
      }
      return results;
    }

    final lower = trimmed.toLowerCase();
    final digits = BrFormat.digitsOnly(trimmed);
    final results = <CustomerLookupMatch>[];

    for (final customer in list) {
      final customerDevices = devicesForCustomer(customer.id);
      MockPhysicalDevice? matchedDevice;
      for (final d in customerDevices) {
        if (d.apCode.toLowerCase().contains(lower) ||
            (d.serialNumber?.toLowerCase().contains(lower) ?? false) ||
            d.label.toLowerCase().contains(lower) ||
            d.typeBrandModel.toLowerCase().contains(lower)) {
          matchedDevice = d;
          break;
        }
      }

      final matchesCustomer =
          customer.name.toLowerCase().contains(lower) ||
          customer.phone.toLowerCase().contains(lower) ||
          (customer.document?.toLowerCase().contains(lower) ?? false) ||
          customer.secondaryPhones.any(
            (p) =>
                p.name.toLowerCase().contains(lower) ||
                p.number.toLowerCase().contains(lower),
          ) ||
          (digits.isNotEmpty && _customerMatchesDigits(customer, digits));

      if (matchesCustomer || matchedDevice != null) {
        results.add(
          CustomerLookupMatch(customer: customer, matchedDevice: matchedDevice),
        );
      }
    }

    return results;
  }

  static bool _customerMatchesDigits(MockCustomer customer, String digits) {
    if (digits.isEmpty) return false;
    if (BrFormat.digitsOnly(customer.phone).contains(digits)) return true;
    if (customer.document != null &&
        BrFormat.digitsOnly(customer.document!).contains(digits)) {
      return true;
    }
    for (final p in customer.secondaryPhones) {
      if (BrFormat.digitsOnly(p.number).contains(digits)) return true;
    }
    return false;
  }
}
