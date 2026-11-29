import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';
import 'package:flutter_workshop_front/models/customer_device/minified_customer_device.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

/// Cenários reais da Tela 2 (Detalhes da OS) para validação no protótipo.
enum OrderScenario {
  openRevision(
    label: 'OS Aberta (Revisão)',
    shortDescription: 'Em andamento · Revisão da OS #1380',
  ),
  closedWithin4h(
    label: 'Entregue (< 4h)',
    shortDescription: 'Encerrada há 42min · Desfazer disponível',
  ),
  closedAfter4h(
    label: 'Entregue (> 4h)',
    shortDescription: 'Encerrada há 5 dias · Somente leitura',
  ),
  closedDisposed(
    label: 'Descartado',
    shortDescription: 'Status final · Sem revisão',
  );

  final String label;
  final String shortDescription;

  const OrderScenario({required this.label, required this.shortDescription});
}

/// Dados do aparelho físico vinculado à OS (entidade separada na Onda 2).
class PhysicalDeviceModel {
  final String code;
  final String typeName;
  final String brandName;
  final String modelName;
  final List<String> colors;
  final String label;
  final String serialNumber;
  final String physicalNotes;

  const PhysicalDeviceModel({
    required this.code,
    required this.typeName,
    required this.brandName,
    required this.modelName,
    required this.colors,
    required this.label,
    required this.serialNumber,
    required this.physicalNotes,
  });

  String get fullName => '$typeName $brandName · $modelName';

  PhysicalDeviceModel copyWith({
    String? code,
    String? typeName,
    String? brandName,
    String? modelName,
    List<String>? colors,
    String? label,
    String? serialNumber,
    String? physicalNotes,
  }) {
    return PhysicalDeviceModel(
      code: code ?? this.code,
      typeName: typeName ?? this.typeName,
      brandName: brandName ?? this.brandName,
      modelName: modelName ?? this.modelName,
      colors: colors ?? this.colors,
      label: label ?? this.label,
      serialNumber: serialNumber ?? this.serialNumber,
      physicalNotes: physicalNotes ?? this.physicalNotes,
    );
  }
}

/// Registro de OS anterior do mesmo aparelho físico (aba Histórico do Aparelho).
class DeviceOrderHistoryItem {
  final int orderId;
  final int? originOrderId;
  final StatusEnum status;
  final bool isRevision;
  final bool hasUrgency;
  final String problem;
  final String diagnosis;
  final String? observation;
  final String technicianName;
  final DateTime entryDate;
  final DateTime? departureDate;
  final Money serviceValue;
  final int? warrantyDays;

  const DeviceOrderHistoryItem({
    required this.orderId,
    this.originOrderId,
    required this.status,
    required this.isRevision,
    required this.hasUrgency,
    required this.problem,
    required this.diagnosis,
    this.observation,
    required this.technicianName,
    required this.entryDate,
    this.departureDate,
    required this.serviceValue,
    this.warrantyDays,
  });

  DateTime? get warrantyExpiresAt {
    final departure = departureDate;
    final days = warrantyDays;
    if (departure == null || days == null || days <= 0) return null;
    return departure.add(Duration(days: days));
  }

  bool get isWithinWarranty {
    final expiresAt = warrantyExpiresAt;
    if (expiresAt == null) return false;
    return !DateTime.now().isAfter(expiresAt);
  }
}

/// Resumo de outro aparelho físico do mesmo cliente (aba Outros Aparelhos).
class OtherPhysicalDeviceSummary {
  final String code;
  final String typeName;
  final String brandName;
  final String modelName;
  final List<String> colors;
  final String? label;
  final String? serialNumber;
  final int ordersCount;
  final bool withinWarranty;
  final DeviceOrderHistoryItem latestOrder;

  const OtherPhysicalDeviceSummary({
    required this.code,
    required this.typeName,
    required this.brandName,
    required this.modelName,
    required this.colors,
    this.label,
    this.serialNumber,
    required this.ordersCount,
    required this.withinWarranty,
    required this.latestOrder,
  });

  String get fullTitle => '$typeName $brandName · $modelName';
}

/// Estado completo da OS no protótipo da Onda 2.
class OrderDetailsPrototypeData {
  final DeviceCustomer deviceCustomer;
  final PhysicalDeviceModel physicalDevice;
  final int? originOrderId;
  final List<String> accessories;
  final int? warrantyDays;
  final Duration? undoRemaining;
  final StatusEnum? previousStatusBeforeClose;
  final int? warrantyDaysBeforeClose;
  final int? warrantyDaysBeforeNotApproved;
  final bool hasSubsequentOrder;
  final DateTime? nextOrderEntryDate;
  final List<DeviceOrderHistoryItem> deviceHistory;
  final List<OtherPhysicalDeviceSummary> otherPhysicalDevices;

  const OrderDetailsPrototypeData({
    required this.deviceCustomer,
    required this.physicalDevice,
    this.originOrderId,
    required this.accessories,
    this.warrantyDays,
    this.undoRemaining,
    this.previousStatusBeforeClose,
    this.warrantyDaysBeforeClose,
    this.warrantyDaysBeforeNotApproved,
    this.hasSubsequentOrder = false,
    this.nextOrderEntryDate,
    required this.deviceHistory,
    this.otherPhysicalDevices = const [],
  });

  DateTime? get warrantyExpiresAt {
    final departure = deviceCustomer.departureDate;
    final days = warrantyDays;
    if (departure == null || days == null || days <= 0) return null;
    return departure.add(Duration(days: days));
  }

  bool get isWithinWarranty {
    final expiresAt = warrantyExpiresAt;
    if (expiresAt == null) return false;
    return !DateTime.now().isAfter(expiresAt);
  }

  /// Última OS entregue anterior do mesmo aparelho (define elegibilidade de revisão).
  DeviceOrderHistoryItem? get latestDeliveredOrder {
    final delivered =
        deviceHistory.where((h) => h.status == StatusEnum.delivered).toList()
          ..sort(
            (a, b) => (b.departureDate ?? b.entryDate).compareTo(
              a.departureDate ?? a.entryDate,
            ),
          );
    return delivered.isEmpty ? null : delivered.first;
  }

  bool get hasPreviousDeliveredOrder => latestDeliveredOrder != null;

  /// OS de origem efetiva (explícita ou última entregue do aparelho).
  DeviceOrderHistoryItem? get effectiveOriginOrder {
    if (originOrderId != null) {
      for (final item in deviceHistory) {
        if (item.orderId == originOrderId) return item;
      }
    }
    return latestDeliveredOrder;
  }

  bool get canUndoClosure =>
      (deviceCustomer.deviceStatus == StatusEnum.delivered ||
          deviceCustomer.deviceStatus == StatusEnum.disposed) &&
      undoRemaining != null &&
      undoRemaining! > Duration.zero &&
      !hasSubsequentOrder;

  OrderDetailsPrototypeData copyWith({
    DeviceCustomer? deviceCustomer,
    PhysicalDeviceModel? physicalDevice,
    int? Function()? originOrderId,
    List<String>? accessories,
    int? Function()? warrantyDays,
    Duration? Function()? undoRemaining,
    StatusEnum? Function()? previousStatusBeforeClose,
    int? Function()? warrantyDaysBeforeClose,
    int? Function()? warrantyDaysBeforeNotApproved,
    bool? hasSubsequentOrder,
    DateTime? Function()? nextOrderEntryDate,
    List<DeviceOrderHistoryItem>? deviceHistory,
    List<OtherPhysicalDeviceSummary>? otherPhysicalDevices,
  }) {
    return OrderDetailsPrototypeData(
      deviceCustomer: deviceCustomer ?? this.deviceCustomer,
      physicalDevice: physicalDevice ?? this.physicalDevice,
      originOrderId: originOrderId != null
          ? originOrderId()
          : this.originOrderId,
      accessories: accessories ?? this.accessories,
      warrantyDays: warrantyDays != null ? warrantyDays() : this.warrantyDays,
      undoRemaining: undoRemaining != null
          ? undoRemaining()
          : this.undoRemaining,
      previousStatusBeforeClose: previousStatusBeforeClose != null
          ? previousStatusBeforeClose()
          : this.previousStatusBeforeClose,
      warrantyDaysBeforeClose: warrantyDaysBeforeClose != null
          ? warrantyDaysBeforeClose()
          : this.warrantyDaysBeforeClose,
      warrantyDaysBeforeNotApproved: warrantyDaysBeforeNotApproved != null
          ? warrantyDaysBeforeNotApproved()
          : this.warrantyDaysBeforeNotApproved,
      hasSubsequentOrder: hasSubsequentOrder ?? this.hasSubsequentOrder,
      nextOrderEntryDate: nextOrderEntryDate != null
          ? nextOrderEntryDate()
          : this.nextOrderEntryDate,
      deviceHistory: deviceHistory ?? this.deviceHistory,
      otherPhysicalDevices: otherPhysicalDevices ?? this.otherPhysicalDevices,
    );
  }
}

/// Fábrica de cenários fictícios realistas para a Tela 2.
abstract final class OrderDetailsMockFactory {
  static const List<String> technicians = [
    'Carlos Eduardo',
    'Fernanda Lima',
    'Rafael Souza',
  ];

  static const List<String> registeredAccessories = [
    'Prato de vidro',
    'Aro giratório',
    'Cabo de força',
    'Manual do fabricante',
    'Grade metálica',
    'Tampa',
    'Controle remoto',
    'Base carregadora',
    'Bateria',
    'Carregador',
  ];

  static OrderDetailsPrototypeData buildScenario(OrderScenario scenario) {
    final now = DateTime.now();
    const basePhysicalDevice = PhysicalDeviceModel(
      code: 'AP-0482',
      typeName: 'Micro-ondas',
      brandName: 'Brastemp',
      modelName: 'BMO40AR',
      colors: ['Inox', 'Preto'],
      label: 'Fita amarela no cabo',
      serialNumber: 'SN-BR9482710',
      physicalNotes:
          'Pequeno amassado na lateral direita; pés de borracha completos.',
    );

    final phones = [
      CustomerPhones(id: 1, number: '11987654321', isMain: true),
      CustomerPhones(id: 2, number: '1134567890', isMain: false),
    ];

    final otherDevices = [
      MinifiedCustomerDevice(
        deviceId: 1401,
        customerId: 42,
        typeBrandModel: 'Cafeteira Nespresso · Essenza Mini',
        deviceStatus: StatusEnum.ready,
        problem: 'Não aquece a água após descalcificação.',
        hasUrgency: false,
        revision: false,
        entryDate: now.subtract(const Duration(days: 6)),
      ),
      MinifiedCustomerDevice(
        deviceId: 1295,
        customerId: 42,
        typeBrandModel: 'Aspirador Electrolux · Ergorapido',
        deviceStatus: StatusEnum.delivered,
        problem: 'Bateria não segura carga por mais de 3 minutos.',
        hasUrgency: false,
        revision: false,
        entryDate: now.subtract(const Duration(days: 48)),
        departureDate: now.subtract(const Duration(days: 41)),
      ),
    ];

    final history = [
      DeviceOrderHistoryItem(
        orderId: 1380,
        status: StatusEnum.delivered,
        isRevision: false,
        hasUrgency: false,
        problem: 'Não esquenta os alimentos, painel liga normalmente.',
        diagnosis:
            'Substituição do magnetron e capacitor de alta tensão (peça original).',
        observation: 'Testado em bancada por 5 minutos com carga térmica.',
        technicianName: 'Carlos Eduardo',
        entryDate: now.subtract(const Duration(days: 38)),
        departureDate: now.subtract(const Duration(days: 33)),
        serviceValue: const Money.fromCents(28000),
        warrantyDays: 90,
      ),
      DeviceOrderHistoryItem(
        orderId: 1188,
        originOrderId: 1124,
        status: StatusEnum.delivered,
        isRevision: true,
        hasUrgency: true,
        problem: 'Leve ruído no prato giratório após 15 dias da troca.',
        diagnosis: 'Reajuste do eixo central e lubrificação do acoplador.',
        observation: 'Atendimento em garantia sem cobrança adicional.',
        technicianName: 'Fernanda Lima',
        entryDate: now.subtract(const Duration(days: 175)),
        departureDate: now.subtract(const Duration(days: 174)),
        serviceValue: Money.zero,
        warrantyDays: 90,
      ),
      DeviceOrderHistoryItem(
        orderId: 1124,
        status: StatusEnum.delivered,
        isRevision: false,
        hasUrgency: true,
        problem: 'Prato giratório travando com estalos fortes.',
        diagnosis: 'Troca do motor do prato giratório e limpeza da cruzeta.',
        observation: 'Cliente solicitou prioridade por uso comercial.',
        technicianName: 'Fernanda Lima',
        entryDate: now.subtract(const Duration(days: 195)),
        departureDate: now.subtract(const Duration(days: 190)),
        serviceValue: const Money.fromCents(14500),
        warrantyDays: 90,
      ),
      DeviceOrderHistoryItem(
        orderId: 891,
        status: StatusEnum.delivered,
        isRevision: false,
        hasUrgency: false,
        problem: 'Membrana do painel falhando nas teclas 3 e Iniciar.',
        diagnosis: 'Substituição da membrana frontal e revisão de contatos.',
        observation: 'Limpeza interna completa do painel.',
        technicianName: 'Rafael Souza',
        entryDate: now.subtract(const Duration(days: 420)),
        departureDate: now.subtract(const Duration(days: 415)),
        serviceValue: const Money.fromCents(16000),
        warrantyDays: 90,
      ),
    ];

    final otherPhysicalDevices = [
      OtherPhysicalDeviceSummary(
        code: 'AP-0483',
        typeName: 'Cafeteira',
        brandName: 'Nespresso',
        modelName: 'Essenza Mini',
        colors: const ['Preto', 'Vermelho'],
        label: 'Sem cápsula',
        serialNumber: 'SN-NP204918',
        ordersCount: 2,
        withinWarranty: false,
        latestOrder: DeviceOrderHistoryItem(
          orderId: 1401,
          status: StatusEnum.ready,
          isRevision: false,
          hasUrgency: false,
          problem: 'Não aquece a água após descalcificação.',
          diagnosis: 'Troca do termobloco e limpeza da bomba.',
          technicianName: 'Fernanda Lima',
          entryDate: now.subtract(const Duration(days: 6)),
          serviceValue: const Money.fromCents(18000),
          warrantyDays: 90,
        ),
      ),
      OtherPhysicalDeviceSummary(
        code: 'AP-0411',
        typeName: 'Aspirador',
        brandName: 'Electrolux',
        modelName: 'Ergorapido',
        colors: const ['Cinza'],
        label: 'Base carregadora inclusa',
        serialNumber: 'SN-EL773120',
        ordersCount: 3,
        withinWarranty: true,
        latestOrder: DeviceOrderHistoryItem(
          orderId: 1295,
          status: StatusEnum.delivered,
          isRevision: false,
          hasUrgency: false,
          problem: 'Bateria não segura carga por mais de 3 minutos.',
          diagnosis: 'Substituição do pack de células 18V.',
          technicianName: 'Rafael Souza',
          entryDate: now.subtract(const Duration(days: 48)),
          departureDate: now.subtract(const Duration(days: 41)),
          serviceValue: const Money.fromCents(22000),
          warrantyDays: 90,
        ),
      ),
    ];

    switch (scenario) {
      case OrderScenario.openRevision:
        return OrderDetailsPrototypeData(
          originOrderId: 1380,
          accessories: const [
            'Prato de vidro',
            'Aro giratório',
            'Cabo de força',
            'Manual do fabricante',
          ],
          warrantyDays: 90,
          undoRemaining: null,
          physicalDevice: basePhysicalDevice,
          deviceHistory: history,
          otherPhysicalDevices: otherPhysicalDevices,
          deviceCustomer: DeviceCustomer(
            deviceId: 1423,
            customerId: 42,
            customerName: 'Mariana Oliveira Santos',
            deviceStatus: StatusEnum.inProgress,
            brandName: basePhysicalDevice.brandName,
            modelName: basePhysicalDevice.modelName,
            typeName: basePhysicalDevice.typeName,
            technicianId: 1,
            technicianName: 'Carlos Eduardo',
            problem:
                'Voltou a parar de aquecer após 3 semanas de uso (retorno em garantia da OS #1380).',
            observation:
                'Cliente relatou cheiro leve de componente ao desligar.',
            budget:
                'Revisão em garantia: inspeção do diodo de alta e conector do magnetron sem custo adicional.',
            serviceValue: Money.zero,
            budgetFee: Money.zero,
            hasUrgency: true,
            revision: true,
            deviceColors: basePhysicalDevice.colors,
            entryDate: now.subtract(const Duration(days: 2)),
            departureDate: null,
            lastUpdate: now.subtract(const Duration(hours: 3)),
            customerPhones: phones,
            otherDevices: otherDevices,
            payments: const [],
            customerContacts: [
              CustomerContact(
                id: 1,
                deviceId: 1423,
                technicianId: 1,
                technicianName: 'Carlos Eduardo',
                phone: '11987654321',
                phoneNumber: '11987654321',
                type: 'WhatsApp',
                hasMadeContact: true,
                lastContact: now.subtract(const Duration(days: 1)),
                conversation:
                    'Confirmado recebimento em revisão prioritária. Previsão de retorno até amanhã.',
                deviceStatus: StatusEnum.inProgress,
              ),
              CustomerContact(
                id: 2,
                deviceId: 1423,
                technicianId: 2,
                technicianName: 'Fernanda Lima',
                phone: '11987654321',
                phoneNumber: '11987654321',
                type: 'Ligação',
                hasMadeContact: false,
                lastContact: now.subtract(const Duration(hours: 5)),
                conversation:
                    'Tentativa de contato para confirmar horário de retirada.',
                deviceStatus: StatusEnum.inProgress,
              ),
            ],
          ),
        );

      case OrderScenario.closedWithin4h:
        return OrderDetailsPrototypeData(
          originOrderId: null,
          accessories: const ['Prato de vidro', 'Aro giratório'],
          warrantyDays: 90,
          undoRemaining: const Duration(hours: 3, minutes: 18),
          previousStatusBeforeClose: StatusEnum.ready,
          warrantyDaysBeforeClose: 90,
          physicalDevice: basePhysicalDevice,
          deviceHistory: history.skip(1).toList(),
          otherPhysicalDevices: otherPhysicalDevices,
          deviceCustomer: DeviceCustomer(
            deviceId: 1423,
            customerId: 42,
            customerName: 'Mariana Oliveira Santos',
            deviceStatus: StatusEnum.delivered,
            brandName: basePhysicalDevice.brandName,
            modelName: basePhysicalDevice.modelName,
            typeName: basePhysicalDevice.typeName,
            technicianId: 1,
            technicianName: 'Carlos Eduardo',
            problem: 'Não esquenta os alimentos, painel liga normalmente.',
            observation:
                'Entregue testado em bancada por 5 minutos com copo de água.',
            budget:
                'Troca do magnetron + capacitor de alta tensão + teste térmico completo.',
            serviceValue: const Money.fromCents(28000),
            budgetFee: const Money.fromCents(4000),
            hasUrgency: false,
            revision: false,
            deviceColors: basePhysicalDevice.colors,
            entryDate: now.subtract(const Duration(days: 5)),
            departureDate: now.subtract(const Duration(minutes: 42)),
            lastUpdate: now.subtract(const Duration(minutes: 42)),
            customerPhones: phones,
            otherDevices: otherDevices,
            payments: [
              CustomerDevicePayment(
                paymentId: 101,
                paymentDate: now.subtract(const Duration(days: 5)),
                paymentType: PaymentType.pix,
                paymentValue: const Money.fromCents(4000),
                category: PaymentCategory.budgetFee,
                receivedBy: 'Ana Paula',
              ),
              CustomerDevicePayment(
                paymentId: 102,
                paymentDate: now.subtract(const Duration(minutes: 45)),
                paymentType: PaymentType.credito,
                paymentValue: const Money.fromCents(24000),
                category: PaymentCategory.service,
                receivedBy: 'Ana Paula',
              ),
            ],
            customerContacts: [
              CustomerContact(
                id: 3,
                deviceId: 1423,
                technicianId: 1,
                technicianName: 'Carlos Eduardo',
                phone: '11987654321',
                phoneNumber: '11987654321',
                type: 'WhatsApp',
                hasMadeContact: true,
                lastContact: now.subtract(const Duration(hours: 4)),
                conversation:
                    'Aparelho pronto para retirada. Valor restante R\$ 240,00.',
                deviceStatus: StatusEnum.ready,
              ),
            ],
          ),
        );

      case OrderScenario.closedAfter4h:
        return OrderDetailsPrototypeData(
          originOrderId: null,
          accessories: const ['Prato de vidro', 'Aro giratório'],
          warrantyDays: 90,
          undoRemaining: null,
          previousStatusBeforeClose: StatusEnum.ready,
          warrantyDaysBeforeClose: 90,
          physicalDevice: basePhysicalDevice,
          deviceHistory: history.skip(1).toList(),
          otherPhysicalDevices: otherPhysicalDevices,
          deviceCustomer: DeviceCustomer(
            deviceId: 1423,
            customerId: 42,
            customerName: 'Mariana Oliveira Santos',
            deviceStatus: StatusEnum.delivered,
            brandName: basePhysicalDevice.brandName,
            modelName: basePhysicalDevice.modelName,
            typeName: basePhysicalDevice.typeName,
            technicianId: 1,
            technicianName: 'Carlos Eduardo',
            problem: 'Não esquenta os alimentos, painel liga normalmente.',
            observation: 'Cliente retirou pessoalmente após validação.',
            budget:
                'Troca do magnetron + capacitor de alta tensão + teste térmico completo.',
            serviceValue: const Money.fromCents(28000),
            budgetFee: const Money.fromCents(4000),
            hasUrgency: false,
            revision: false,
            deviceColors: basePhysicalDevice.colors,
            entryDate: now.subtract(const Duration(days: 10)),
            departureDate: now.subtract(const Duration(days: 5)),
            lastUpdate: now.subtract(const Duration(days: 5)),
            customerPhones: phones,
            otherDevices: otherDevices,
            payments: [
              CustomerDevicePayment(
                paymentId: 101,
                paymentDate: now.subtract(const Duration(days: 10)),
                paymentType: PaymentType.pix,
                paymentValue: const Money.fromCents(4000),
                category: PaymentCategory.budgetFee,
                receivedBy: 'Ana Paula',
              ),
              CustomerDevicePayment(
                paymentId: 102,
                paymentDate: now.subtract(const Duration(days: 5)),
                paymentType: PaymentType.debito,
                paymentValue: const Money.fromCents(24000),
                category: PaymentCategory.service,
                receivedBy: 'Ana Paula',
              ),
            ],
            customerContacts: [
              CustomerContact(
                id: 4,
                deviceId: 1423,
                technicianId: 1,
                technicianName: 'Carlos Eduardo',
                phone: '11987654321',
                phoneNumber: '11987654321',
                type: 'WhatsApp',
                hasMadeContact: true,
                lastContact: now.subtract(const Duration(days: 6)),
                conversation: 'Orçamento aprovado pelo cliente via WhatsApp.',
                deviceStatus: StatusEnum.approved,
              ),
            ],
          ),
        );

      case OrderScenario.closedDisposed:
        return OrderDetailsPrototypeData(
          originOrderId: null,
          accessories: const [],
          warrantyDays: null,
          undoRemaining: const Duration(hours: 2, minutes: 15),
          previousStatusBeforeClose: StatusEnum.notApproved,
          warrantyDaysBeforeClose: null,
          physicalDevice: basePhysicalDevice.copyWith(
            physicalNotes:
                'Carcaça com oxidação severa na cavidade interna; cliente autorizou descarte.',
          ),
          deviceHistory: history.skip(1).toList(),
          otherPhysicalDevices: otherPhysicalDevices,
          deviceCustomer: DeviceCustomer(
            deviceId: 1423,
            customerId: 42,
            customerName: 'Mariana Oliveira Santos',
            deviceStatus: StatusEnum.disposed,
            brandName: basePhysicalDevice.brandName,
            modelName: basePhysicalDevice.modelName,
            typeName: basePhysicalDevice.typeName,
            technicianId: 3,
            technicianName: 'Rafael Souza',
            problem:
                'Curto na placa inversora e cavidade perfurada por ferrugem.',
            observation:
                'Orçamento inviável; cliente optou por descarte ecológico na oficina.',
            budget: 'Inviável para reparo (troca de cavidade indisponível).',
            serviceValue: Money.zero,
            budgetFee: const Money.fromCents(4000),
            hasUrgency: false,
            revision: false,
            deviceColors: basePhysicalDevice.colors,
            entryDate: now.subtract(const Duration(days: 14)),
            departureDate: now.subtract(const Duration(days: 8)),
            lastUpdate: now.subtract(const Duration(days: 8)),
            customerPhones: phones,
            otherDevices: otherDevices,
            payments: [
              CustomerDevicePayment(
                paymentId: 103,
                paymentDate: now.subtract(const Duration(days: 14)),
                paymentType: PaymentType.dinheiro,
                paymentValue: const Money.fromCents(4000),
                category: PaymentCategory.budgetFee,
                receivedBy: 'Ana Paula',
              ),
            ],
            customerContacts: [
              CustomerContact(
                id: 5,
                deviceId: 1423,
                technicianId: 3,
                technicianName: 'Rafael Souza',
                phone: '11987654321',
                phoneNumber: '11987654321',
                type: 'Ligação',
                hasMadeContact: true,
                lastContact: now.subtract(const Duration(days: 9)),
                conversation:
                    'Cliente informado da inviabilidade e autorizou o descarte.',
                deviceStatus: StatusEnum.notApproved,
              ),
            ],
          ),
        );
    }
  }
}
