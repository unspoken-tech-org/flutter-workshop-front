import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';

/// Código de exibição da OS no padrão do Design System (`OS-0001`).
String newOrderOrderCode(int orderId) =>
    'OS-${orderId.toString().padLeft(4, '0')}';

/// Data/hora curta do Stitch (`dd/MM HH:mm`) para as faixas da Nova OS.
String newOrderShortDateTime(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)} '
      '${two(value.hour)}:${two(value.minute)}';
}

class NewOrderCustomer {
  final int id;
  final int? matchedCustomerDeviceId;
  final String name;
  final String phone;
  final List<({String name, String number})> secondaryPhones;
  final String? document;
  final String? gender;
  final String? notes;

  const NewOrderCustomer({
    required this.id,
    required this.name,
    required this.phone,
    this.secondaryPhones = const [],
    this.document,
    this.gender,
    this.notes,
    this.matchedCustomerDeviceId,
  });
}

class NewOrderLastOrder {
  final int orderId;
  final StatusEnum status;
  final DateTime entryDate;
  final DateTime? departureDate;
  final int? warrantyDays;
  final String completedAgoLabel;
  final String serviceSummary;
  final Money totalValue;

  const NewOrderLastOrder({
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

class NewOrderDevice {
  final int customerDeviceId;
  final String apCode;
  final int customerId;
  final int typeId;
  final String type;
  final int brandId;
  final String brand;
  final int modelId;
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
  final NewOrderLastOrder? lastOrder;
  final NewOrderLastOrder? lastDeliveredOrder;

  const NewOrderDevice({
    required this.customerDeviceId,
    required this.apCode,
    required this.customerId,
    required this.typeId,
    required this.type,
    required this.brandId,
    required this.brand,
    required this.modelId,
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

  String get typeBrandModel => '$type $brand $model'.trim().capitalizeAllWords;

  bool get isBlockedForNewOrder => hasOpenOrder || disposed;

  NewOrderLastOrder? get effectiveLastDeliveredOrder {
    if (lastDeliveredOrder != null) return lastDeliveredOrder;
    if (lastOrder?.status == StatusEnum.delivered) return lastOrder;
    return null;
  }

  bool get hasPreviousDeliveredOrder => effectiveLastDeliveredOrder != null;

  bool get isOriginWithinWarranty =>
      effectiveLastDeliveredOrder?.isWithinWarranty ?? inWarranty;
}

class NewOrderLookupMatch {
  final NewOrderCustomer customer;
  final NewOrderDevice? matchedDevice;
  final int? matchedOrderId;
  final int? devicesCount;

  const NewOrderLookupMatch({
    this.devicesCount,
    required this.customer,
    this.matchedDevice,
    this.matchedOrderId,
  });
}

class NewDeviceDraft {
  int? typeId;
  int? brandId;
  int? modelId;
  String type;
  String brand;
  String model;
  List<String> colors;
  String label;
  String serialNumber;
  String physicalNotes;
  DeviceVoltage? voltage;
  bool clonedFromExisting;
  String? sourceApCode;

  /// Leitura de etiqueta que preencheu este rascunho (enviada na OS).
  String? labelScanId;

  NewDeviceDraft({
    this.typeId,
    this.brandId,
    this.modelId,
    this.type = '',
    this.brand = '',
    this.model = '',
    List<String>? colors,
    this.label = '',
    this.serialNumber = '',
    this.physicalNotes = '',
    this.voltage,
    this.clonedFromExisting = false,
    this.sourceApCode,
    this.labelScanId,
  }) : colors = colors ?? <String>[];
}

/// Catálogos reais (API) usados pelos passos 2 e 3.
class NewOrderCatalog {
  final List<String> deviceTypes;
  final List<String> deviceBrands;
  final List<ColorModel> colors;
  final List<String> accessories;
  final List<String> Function(String deviceType) suggestionsFor;

  const NewOrderCatalog({
    this.deviceTypes = const [],
    this.deviceBrands = const [],
    this.colors = const [],
    this.accessories = const [],
    this.suggestionsFor = _noSuggestions,
  });

  static List<String> _noSuggestions(String _) => const [];
}

NewOrderCustomer newOrderCustomerFrom(CustomerLookupItem item) {
  return NewOrderCustomer(
    id: item.customerId,
    name: item.name,
    phone: item.primaryPhone ?? '',
    document: item.cpf,
    notes: item.notes,
    matchedCustomerDeviceId: item.matchedCustomerDeviceId,
  );
}

String _agoLabel(CustomerDeviceOrderSummary order, DateTime now) {
  final base = order.departureDate ?? order.closedAt;
  return _completedAgoLabel(
    entryDate: order.entryDate,
    base: base,
    status: order.status,
    now: now,
  );
}

String _completedAgoLabel({
  required DateTime entryDate,
  required DateTime? base,
  required StatusEnum status,
  required DateTime now,
}) {
  if (base == null) {
    final days = now.difference(entryDate).inDays;
    return 'Na oficina há $days dia${days == 1 ? '' : 's'}';
  }
  final days = now.difference(base).inDays;
  final verb = status == StatusEnum.disposed ? 'Descartado' : 'Entregue';
  if (days <= 60) return '$verb há $days dia${days == 1 ? '' : 's'}';
  return '$verb em ${BrFormat.date(base)}';
}

NewOrderDevice newOrderDeviceFrom(CustomerDeviceSummary d, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final last = d.lastOrder;
  return NewOrderDevice(
    customerDeviceId: d.id,
    apCode: d.code,
    customerId: d.customerId,
    typeId: d.typeId,
    type: d.typeName,
    brandId: d.brandId,
    brand: d.brandName,
    modelId: d.modelId,
    model: d.modelName,
    colors: d.colors.map((c) => c.name).toList(),
    label: d.label ?? '',
    serialNumber: d.serialNumber,
    physicalNotes: d.physicalNotes ?? '',
    inWarranty: d.inWarranty ?? false,
    warrantyUntilLabel: d.warrantyUntil == null
        ? null
        : 'Garantia até ${BrFormat.date(d.warrantyUntil!)}',
    hasOpenOrder: d.hasOpenOrder,
    openOrderId: d.openOrderId,
    disposed: d.disposed,
    lastOrder: last == null
        ? null
        : NewOrderLastOrder(
            orderId: last.id,
            status: last.status,
            entryDate: last.entryDate,
            departureDate: last.departureDate ?? last.closedAt,
            warrantyDays: last.warrantyDays,
            completedAgoLabel: _agoLabel(last, today),
            serviceSummary: (last.budget?.trim().isNotEmpty ?? false)
                ? last.budget!
                : last.problem,
            totalValue: last.serviceValue,
          ),
  );
}

/// Resume uma OS entregue carregada da API como origem de revisão (A13).
///
/// Devolve `null` quando a OS não está `ENTREGUE`, pois só ela pode ser
/// origem de uma revisão.
NewOrderLastOrder? newOrderLastOrderFrom(ServiceOrder order, {DateTime? now}) {
  if (order.status != StatusEnum.delivered) return null;
  final today = now ?? DateTime.now();
  final departure = order.departureDate ?? order.closedAt;
  return NewOrderLastOrder(
    orderId: order.id,
    status: order.status,
    entryDate: order.entryDate,
    departureDate: departure,
    warrantyDays: order.warrantyDays,
    completedAgoLabel: _completedAgoLabel(
      entryDate: order.entryDate,
      base: departure,
      status: order.status,
      now: today,
    ),
    serviceSummary: (order.budget?.trim().isNotEmpty ?? false)
        ? order.budget!
        : order.problem,
    totalValue: order.serviceValue,
  );
}
