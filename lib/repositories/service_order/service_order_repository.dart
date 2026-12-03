import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/input_payment.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';
import 'package:flutter_workshop_front/services/customer_contact/customer_contact_service.dart';
import 'package:flutter_workshop_front/services/notification_template/notification_template_service.dart';
import 'package:flutter_workshop_front/services/payment/payment_service.dart';
import 'package:flutter_workshop_front/services/service_order/service_order_service.dart';

class ServiceOrderRepository {
  ServiceOrderRepository({
    required ServiceOrderService serviceOrderService,
    required PaymentService paymentService,
    required CustomerContactService customerContactService,
    required NotificationTemplateService notificationTemplateService,
  }) : _serviceOrderService = serviceOrderService,
       _paymentService = paymentService,
       _customerContactService = customerContactService,
       _notificationTemplateService = notificationTemplateService;

  final ServiceOrderService _serviceOrderService;
  final PaymentService _paymentService;
  final CustomerContactService _customerContactService;
  final NotificationTemplateService _notificationTemplateService;

  Future<Result<ServiceOrder>> open(
    CreateServiceOrderInput input, {
    required String idempotencyKey,
  }) => _serviceOrderService.open(input, idempotencyKey: idempotencyKey);

  Future<Result<Page<ServiceOrderSummary>>> list(ServiceOrderQuery query) =>
      query.hasSearchTerm
      ? _serviceOrderService.search(query)
      : _serviceOrderService.list(query);

  Future<Result<DeviceStatistics>> getStatistics() =>
      _serviceOrderService.statistics();

  Future<Result<ServiceOrder>> getById(int id) =>
      _serviceOrderService.findById(id);

  Future<Result<ServiceOrder>> update(int id, UpdateServiceOrderInput input) =>
      _serviceOrderService.patch(id, input);

  Future<Result<ServiceOrder>> correctDepartureDate(
    int id,
    DateTime departureDate,
  ) => _serviceOrderService.correctDepartureDate(id, departureDate);

  Future<Result<ServiceOrder>> changeStatus(
    int id,
    StatusEnum status, {
    StatusChangeNotification? notification,
  }) =>
      _serviceOrderService.changeStatus(id, status, notification: notification);

  Future<Result<ServiceOrder>> undoClose(int id) =>
      _serviceOrderService.undoClose(id);

  Future<Result<ServiceOrder>> setUrgency(int id, {required bool urgency}) =>
      _serviceOrderService.setUrgency(id, urgency: urgency);

  Future<Result<ServiceOrder>> setRevision(
    int id, {
    required bool revision,
    int? originOrderId,
  }) => _serviceOrderService.setRevision(
    id,
    revision: revision,
    originOrderId: originOrderId,
  );

  Future<Result<AccessoriesResult>> searchAccessories({
    String? query,
    int? typeId,
  }) => _serviceOrderService.searchAccessories(query: query, typeId: typeId);

  Future<Result<void>> createPayment(InputPayment payment) =>
      _paymentService.createPayment(payment);

  Future<Result<void>> createContact(InputCustomerContact contact) =>
      _customerContactService.createCustomerContact(contact);

  Future<Result<void>> updateContact(
    int contactId,
    InputCustomerContact contact,
  ) => _customerContactService.updateCustomerContact(contactId, contact);

  /// Marca como enviado à mão um contato automático que falhou.
  Future<Result<void>> markContactSent(int contactId) =>
      _customerContactService.markSent(contactId);

  /// Template de notificação automática pela chave (`SERVICE_ORDER_*`).
  Future<Result<NotificationTemplate>> getNotificationTemplate(String key) =>
      _notificationTemplateService.find(key);
}
