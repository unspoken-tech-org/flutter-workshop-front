import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';

class MockCustomer {
  final int id;
  final String name;
  final String phone;
  final String? document;
  final String? notes;

  const MockCustomer({
    required this.id,
    required this.name,
    required this.phone,
    this.document,
    this.notes,
  });
}

class MockLastOrderSummary {
  final int orderId;
  final String dateLabel;
  final String completedAgoLabel;
  final String serviceSummary;
  final Money totalValue;

  const MockLastOrderSummary({
    required this.orderId,
    required this.dateLabel,
    required this.completedAgoLabel,
    required this.serviceSummary,
    required this.totalValue,
  });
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
  final MockLastOrderSummary? lastOrder;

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
    this.lastOrder,
  });

  String get typeBrandModel => '$type $brand $model';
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

  static const List<MockPhysicalDevice> devices = [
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
      warrantyUntilLabel: 'Garantia até 18/01/2027',
      lastOrder: MockLastOrderSummary(
        orderId: 1042,
        dateLabel: '18/10/2026',
        completedAgoLabel: 'Entregue há 40 dias',
        serviceSummary: 'Troca de escovas de carvão e rolamento do induzido',
        totalValue: Money.fromCents(18500),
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
        dateLabel: '12/04/2026',
        completedAgoLabel: 'Entregue há 7 meses',
        serviceSummary: 'Substituição de vedações da bomba e válvula bypass',
        totalValue: Money.fromCents(24000),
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
      warrantyUntilLabel: 'Garantia até 05/02/2027',
      lastOrder: MockLastOrderSummary(
        orderId: 1089,
        dateLabel: '05/11/2026',
        completedAgoLabel: 'Entregue há 22 dias',
        serviceSummary: 'Limpeza interna, graxa e troca de anel O-ring',
        totalValue: Money.fromCents(16000),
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
      lastOrder: MockLastOrderSummary(
        orderId: 845,
        dateLabel: '14/02/2026',
        completedAgoLabel: 'Entregue há 9 meses',
        serviceSummary: 'Troca de interruptor e cabo elétrico',
        totalValue: Money.fromCents(14500),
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
        dateLabel: '03/01/2026',
        completedAgoLabel: 'Entregue há 10 meses',
        serviceSummary: 'Troca de magnetron e capacitor de alta',
        totalValue: Money.fromCents(29000),
      ),
    ),
  ];

  static MockCustomer? findCustomerById(int id) {
    for (final customer in customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }

  static List<MockPhysicalDevice> devicesForCustomer(int customerId) {
    return devices.where((d) => d.customerId == customerId).toList();
  }

  static MockPhysicalDevice? findDeviceByApCode(String rawCode) {
    final normalized = rawCode.trim().toUpperCase();
    if (normalized.isEmpty) return null;
    for (final device in devices) {
      if (device.apCode.toUpperCase() == normalized) {
        return device;
      }
    }
    return null;
  }
}
