import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_detail.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';

ServiceOrder buildServiceOrder({
  int id = 1001,
  String? code,
  StatusEnum status = StatusEnum.inProgress,
  String problem = 'Não liga',
  String? observation,
  String? budget,
  Money budgetFee = const Money.fromCents(5000),
  Money serviceValue = const Money.fromCents(15000),
  bool budgetFeeCollected = false,
  bool urgency = false,
  bool revision = false,
  int? originOrderId,
  int? warrantyDays = 90,
  DateTime? warrantyUntil,
  bool inWarranty = false,
  DateTime? entryDate,
  DateTime? departureDate,
  DateTime? closedAt,
  bool canUndoClose = false,
  DateTime? undoCloseUntil,
  ServiceOrderTechnician? technician = const ServiceOrderTechnician(
    id: 1,
    name: 'Carlos',
  ),
  List<ServiceOrderAccessory> accessories = const [],
  ServiceOrderCustomerDevice? customerDevice,
  ServiceOrderCustomer? customer,
  List<ServiceOrderPayment> payments = const [],
  List<ServiceOrderContact> customerContacts = const [],
  List<ServiceOrderHistoryItem> history = const [],
  List<ServiceOrderSummary> otherOrdersOfSameDevice = const [],
  List<ServiceOrderOtherDevice> otherCustomerDevices = const [],
  List<String> warnings = const [],
  DateTime? originWarrantyUntil,
}) {
  return ServiceOrder(
    id: id,
    code: code ?? 'OS-$id',
    status: status,
    problem: problem,
    observation: observation,
    budget: budget,
    budgetFee: budgetFee,
    serviceValue: serviceValue,
    budgetFeeCollected: budgetFeeCollected,
    urgency: urgency,
    revision: revision,
    originOrderId: originOrderId,
    warrantyDays: warrantyDays,
    warrantyUntil: warrantyUntil,
    inWarranty: inWarranty,
    entryDate: entryDate ?? DateTime(2026, 11, 20, 10, 0),
    departureDate: departureDate,
    closedAt: closedAt,
    canUndoClose: canUndoClose,
    undoCloseUntil: undoCloseUntil,
    technician: technician,
    accessories: accessories,
    customerDevice:
        customerDevice ??
        const ServiceOrderCustomerDevice(
          id: 501,
          code: 'AP-501',
          type: 'Televisor',
          brand: 'Samsung',
          model: 'UN50',
          colors: ['Preto'],
        ),
    customer:
        customer ??
        const ServiceOrderCustomer(
          id: 10,
          name: 'Maria Silva',
          cpf: '12345678901',
          phones: [
            ServiceOrderCustomerPhone(id: 1, number: '11999990000', main: true),
          ],
        ),
    payments: payments,
    customerContacts: customerContacts,
    history: history,
    otherOrdersOfSameDevice: otherOrdersOfSameDevice,
    otherCustomerDevices: otherCustomerDevices,
    warnings: warnings,
    originWarrantyUntil: originWarrantyUntil,
  );
}

ServiceOrderSummary buildServiceOrderSummary({
  int id = 1001,
  String? code,
  int customerDeviceId = 501,
  String? customerDeviceCode,
  int customerId = 10,
  String customerName = 'Maria Silva',
  String type = 'Televisor',
  String brand = 'Samsung',
  String model = 'UN50',
  String? label,
  String? serialNumber,
  StatusEnum status = StatusEnum.inProgress,
  String problem = 'Não liga',
  Money serviceValue = Money.zero,
  Money budgetFee = Money.zero,
  bool urgency = false,
  bool revision = false,
  int? technicianId = 1,
  String? technicianName = 'Carlos',
  DateTime? entryDate,
  DateTime? departureDate,
  int? warrantyDays = 90,
  DateTime? warrantyUntil,
  bool inWarranty = false,
}) {
  return ServiceOrderSummary(
    id: id,
    code: code ?? 'OS-$id',
    customerDeviceId: customerDeviceId,
    customerDeviceCode: customerDeviceCode ?? 'AP-$customerDeviceId',
    customerId: customerId,
    customerName: customerName,
    type: type,
    brand: brand,
    model: model,
    label: label,
    serialNumber: serialNumber,
    status: status,
    problem: problem,
    serviceValue: serviceValue,
    budgetFee: budgetFee,
    urgency: urgency,
    revision: revision,
    technicianId: technicianId,
    technicianName: technicianName,
    entryDate: entryDate ?? DateTime(2026, 11, 20, 10, 0),
    departureDate: departureDate,
    warrantyDays: warrantyDays,
    warrantyUntil: warrantyUntil,
    inWarranty: inWarranty,
  );
}

CustomerDeviceSummary buildCustomerDeviceSummary({
  int id = 501,
  String? code,
  int customerId = 10,
  int typeId = 1,
  String typeName = 'Televisor',
  int brandId = 2,
  String brandName = 'Samsung',
  int modelId = 3,
  String modelName = 'UN50',
  List<CustomerDeviceColor> colors = const [
    CustomerDeviceColor(id: 1, name: 'Preto'),
  ],
  String? label,
  String? serialNumber,
  String? physicalNotes,
  int orderCount = 1,
  CustomerDeviceOrderSummary? lastOrder,
  DateTime? warrantyUntil,
  bool? inWarranty,
  bool disposed = false,
  bool hasOpenOrder = false,
  int? openOrderId,
  List<int> duplicateCandidateIds = const [],
}) {
  return CustomerDeviceSummary(
    id: id,
    code: code ?? 'AP-$id',
    customerId: customerId,
    typeId: typeId,
    typeName: typeName,
    brandId: brandId,
    brandName: brandName,
    modelId: modelId,
    modelName: modelName,
    colors: colors,
    label: label,
    serialNumber: serialNumber,
    physicalNotes: physicalNotes,
    orderCount: orderCount,
    lastOrder: lastOrder,
    warrantyUntil: warrantyUntil,
    inWarranty: inWarranty,
    disposed: disposed,
    hasOpenOrder: hasOpenOrder,
    openOrderId: openOrderId,
    duplicateCandidateIds: duplicateCandidateIds,
  );
}

CustomerDeviceDetail buildCustomerDeviceDetail({
  int id = 501,
  int customerId = 10,
  String customerName = 'Maria Silva',
  List<CustomerDeviceOrderSummary> orders = const [],
}) {
  return CustomerDeviceDetail(
    id: id,
    code: 'AP-$id',
    customerId: customerId,
    customerName: customerName,
    typeId: 1,
    typeName: 'Televisor',
    brandId: 2,
    brandName: 'Samsung',
    modelId: 3,
    modelName: 'UN50',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    disposed: false,
    hasOpenOrder: false,
    duplicateCandidateIds: const [],
    orders: orders,
  );
}

DuplicateCandidateGroup buildDuplicateCandidateGroup({
  int customerId = 10,
  String customerName = 'Maria Silva',
  List<CustomerDeviceSummary>? devices,
}) {
  return DuplicateCandidateGroup(
    customerId: customerId,
    customerName: customerName,
    typeName: 'Televisor',
    brandName: 'Samsung',
    modelName: 'UN50',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    devices:
        devices ??
        [
          buildCustomerDeviceSummary(id: 501),
          buildCustomerDeviceSummary(id: 502),
        ],
  );
}

CustomerLookupItem buildCustomerLookupItem({
  int customerId = 10,
  String name = 'Maria Silva',
  String? cpf = '12345678901',
  String? primaryPhone = '11999990000',
  String? notes,
  CustomerLookupMatch matchedBy = CustomerLookupMatch.customer,
  int? matchedCustomerDeviceId,
  int? matchedServiceOrderId,
}) {
  return CustomerLookupItem(
    customerId: customerId,
    name: name,
    cpf: cpf,
    primaryPhone: primaryPhone,
    notes: notes,
    matchedBy: matchedBy,
    matchedCustomerDeviceId: matchedCustomerDeviceId,
    matchedServiceOrderId: matchedServiceOrderId,
  );
}

Page<T> buildPage<T>(
  List<T> content, {
  int page = 0,
  int size = 20,
  int? totalElements,
  bool? last,
}) {
  final total = totalElements ?? content.length;
  final isLast = last ?? true;
  return Page<T>(
    content: content,
    last: isLast,
    totalPages: total == 0 ? 0 : (total / size).ceil(),
    totalElements: total,
    size: size,
    number: page,
    numberOfElements: content.length,
    first: page == 0,
    empty: content.isEmpty,
  );
}
