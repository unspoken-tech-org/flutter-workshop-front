import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';

/// Código de exibição da OS no padrão do Design System (`OS-0001`).
String orderCodeLabel(int orderId) =>
    'OS-${orderId.toString().padLeft(4, '0')}';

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
  final DeviceVoltage? voltage;

  const PhysicalDeviceModel({
    required this.code,
    required this.typeName,
    required this.brandName,
    required this.modelName,
    required this.colors,
    required this.label,
    required this.serialNumber,
    required this.physicalNotes,
    this.voltage,
  });

  String get fullName => '$typeName $brandName · $modelName';

  static const Object _unset = Object();

  PhysicalDeviceModel copyWith({
    String? code,
    String? typeName,
    String? brandName,
    String? modelName,
    List<String>? colors,
    String? label,
    String? serialNumber,
    String? physicalNotes,
    Object? voltage = _unset,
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
      voltage: identical(voltage, _unset)
          ? this.voltage
          : voltage as DeviceVoltage?,
    );
  }
}

/// Garantia válida até o fim do dia de vencimento (dia da saída + [warrantyDays]).
/// Compara só o dia do calendário, como a API e a Nova OS.
bool _isWithinWarrantyOn({
  required DateTime? departure,
  required int? warrantyDays,
  required DateTime now,
}) {
  if (departure == null || warrantyDays == null || warrantyDays <= 0) {
    return false;
  }
  final lastDay = DateTime(
    departure.year,
    departure.month,
    departure.day + warrantyDays,
  );
  final today = DateTime(now.year, now.month, now.day);
  return !today.isAfter(lastDay);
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

  bool get isWithinWarranty => isWithinWarrantyAt(DateTime.now());

  /// Garantia válida até o fim do dia de vencimento (ver [_isWithinWarrantyOn]).
  bool isWithinWarrantyAt(DateTime now) => _isWithinWarrantyOn(
    departure: departureDate,
    warrantyDays: warrantyDays,
    now: now,
  );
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
  final bool withinWarranty;
  final DeviceOrderHistoryItem? latestOrder;

  /// Última OS do aparelho (resumo enxuto da API: id e status).
  final int? lastOrderId;
  final StatusEnum? lastOrderStatus;

  const OtherPhysicalDeviceSummary({
    required this.code,
    required this.typeName,
    required this.brandName,
    required this.modelName,
    required this.colors,
    this.label,
    this.serialNumber,
    required this.withinWarranty,
    this.latestOrder,
    this.lastOrderId,
    this.lastOrderStatus,
  });

  String get fullTitle => '$typeName $brandName · $modelName';
}

/// Estado completo da OS no protótipo da Onda 2.
class OrderDetailsViewData {
  final DeviceCustomer deviceCustomer;
  final PhysicalDeviceModel physicalDevice;
  final String? customerNotes;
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

  const OrderDetailsViewData({
    required this.deviceCustomer,
    required this.physicalDevice,
    this.customerNotes,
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

  bool get isWithinWarranty => isWithinWarrantyAt(DateTime.now());

  /// Garantia válida até o fim do dia de vencimento (ver [_isWithinWarrantyOn]).
  bool isWithinWarrantyAt(DateTime now) => _isWithinWarrantyOn(
    departure: deviceCustomer.departureDate,
    warrantyDays: warrantyDays,
    now: now,
  );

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

  OrderDetailsViewData copyWith({
    DeviceCustomer? deviceCustomer,
    PhysicalDeviceModel? physicalDevice,
    String? customerNotes,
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
    return OrderDetailsViewData(
      deviceCustomer: deviceCustomer ?? this.deviceCustomer,
      physicalDevice: physicalDevice ?? this.physicalDevice,
      customerNotes: customerNotes ?? this.customerNotes,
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

/// Listas de apoio dos formulários da tela (técnicos e acessórios cadastrados),
/// providas pela página a partir do `CatalogRepository`.
class OrderDetailsCatalog {
  final List<String> technicians;
  final List<String> accessories;

  const OrderDetailsCatalog({
    this.technicians = const [],
    this.accessories = const [],
  });
}

/// Converte a OS da API no modelo de exibição da tela de Detalhes da OS.
OrderDetailsViewData orderDetailsViewDataFrom(
  ServiceOrder order, {
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final device = order.customerDevice;
  final laterOrders = order.otherOrdersOfSameDevice
      .where((o) => o.entryDate.isAfter(order.entryDate))
      .toList();
  laterOrders.sort((a, b) => a.entryDate.compareTo(b.entryDate));
  final undoUntil = order.undoCloseUntil;

  return OrderDetailsViewData(
    customerNotes: order.customer.notes,
    deviceCustomer: DeviceCustomer(
      deviceId: order.id,
      customerId: order.customer.id,
      customerName: order.customer.name,
      deviceStatus: order.status,
      brandName: device.brand,
      modelName: device.model,
      typeName: device.type,
      technicianId: order.technician?.id,
      technicianName: order.technician?.name,
      problem: order.problem,
      observation: order.observation ?? '',
      budget: order.budget,
      serviceValue: order.serviceValue,
      budgetFee: order.budgetFee,
      hasUrgency: order.urgency,
      revision: order.revision,
      deviceColors: device.colors,
      entryDate: order.entryDate,
      departureDate: order.departureDate,
      lastUpdate: order.lastUpdate,
      customerContacts: [
        for (final c in order.customerContacts)
          CustomerContact(
            id: c.id,
            deviceId: order.id,
            technicianId: c.technicianId,
            technicianName: c.technicianName,
            phone: c.phone,
            phoneNumber: c.phone,
            phoneLabel: c.phoneLabel,
            mainPhone: c.mainPhone,
            automated: c.automated,
            deliveryStatus: c.deliveryStatus,
            type: c.type ?? '',
            hasMadeContact: c.hasMadeContact,
            lastContact: c.lastContact,
            conversation: c.conversation,
            deviceStatus: StatusEnum.fromDbName(c.deviceStatus),
          ),
      ],
      customerPhones: [
        for (final p in order.customer.phones)
          CustomerPhones(
            id: p.id,
            number: p.number,
            isMain: p.main,
            name: p.name,
          ),
      ],
      payments: [
        for (final p in order.payments)
          CustomerDevicePayment(
            paymentId: p.id,
            paymentDate: p.paymentDate,
            paymentType: PaymentType.fromString(p.paymentType),
            paymentValue: p.paymentValue,
            category: PaymentCategory.fromString(p.category),
            receivedBy: p.receivedBy,
          ),
      ],
    ),
    physicalDevice: PhysicalDeviceModel(
      code: device.code,
      typeName: device.type,
      brandName: device.brand,
      modelName: device.model,
      colors: device.colors,
      label: device.label ?? '',
      serialNumber: device.serialNumber ?? '',
      physicalNotes: device.physicalNotes ?? '',
      voltage: device.voltage,
    ),
    originOrderId: order.originOrderId,
    accessories: [for (final a in order.accessories) a.name],
    warrantyDays: order.warrantyDays,
    undoRemaining: order.canUndoClose && undoUntil != null
        ? undoUntil.difference(reference)
        : null,
    previousStatusBeforeClose: _previousStatus(order),
    hasSubsequentOrder: laterOrders.isNotEmpty,
    nextOrderEntryDate: laterOrders.isEmpty
        ? null
        : laterOrders.first.entryDate,
    deviceHistory: [
      for (final o in order.otherOrdersOfSameDevice)
        DeviceOrderHistoryItem(
          orderId: o.id,
          status: o.status,
          isRevision: o.revision,
          hasUrgency: o.urgency,
          problem: o.problem,
          diagnosis: '',
          technicianName: o.technicianName ?? '',
          entryDate: o.entryDate,
          departureDate: o.departureDate,
          serviceValue: o.serviceValue,
          warrantyDays: o.warrantyDays,
        ),
    ],
    otherPhysicalDevices: [
      for (final d in order.otherCustomerDevices)
        OtherPhysicalDeviceSummary(
          code: d.code,
          typeName: d.type,
          brandName: d.brand,
          modelName: d.model,
          colors: const [],
          label: d.label,
          serialNumber: d.serialNumber,
          withinWarranty: false,
          lastOrderId: d.lastOrderId,
          lastOrderStatus: d.lastOrderStatus,
        ),
    ],
  );
}

const _statusHistoryField = 'device_status';

/// Status anterior ao encerramento, lido do histórico de alterações da OS.
///
/// O histórico da API vem ordenado do mais recente para o mais antigo, então a
/// primeira transição de status que encerra a OS (`ENTREGUE`/`DESCARTADO`) é a
/// que antecede o encerramento atual.
StatusEnum? _previousStatus(ServiceOrder order) {
  for (final item in order.history) {
    if (item.field != _statusHistoryField) continue;
    final oldValue = item.oldValue;
    final newValue = item.newValue;
    if (oldValue == null || newValue == null) continue;
    if (!StatusEnum.fromDbName(newValue).isClosed) continue;
    final oldStatus = StatusEnum.fromDbName(oldValue);
    if (oldStatus == StatusEnum.unknown || oldStatus.isClosed) continue;
    return oldStatus;
  }
  return null;
}
