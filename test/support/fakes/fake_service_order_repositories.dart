import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_detail.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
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
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';

class FakeServiceOrderRepository extends Fake
    implements ServiceOrderRepository {
  Future<Result<ServiceOrder>> Function(
    CreateServiceOrderInput input,
    String idempotencyKey,
  )?
  onOpen;
  Future<Result<Page<ServiceOrderSummary>>> Function(ServiceOrderQuery query)?
  onList;
  Future<Result<DeviceStatistics>> Function()? onGetStatistics;
  Future<Result<ServiceOrder>> Function(int id)? onGetById;
  Future<Result<ServiceOrder>> Function(int id, UpdateServiceOrderInput input)?
  onUpdate;
  Future<Result<ServiceOrder>> Function(int id, DateTime departureDate)?
  onCorrectDepartureDate;
  Future<Result<ServiceOrder>> Function(int id, StatusEnum status)?
  onChangeStatus;
  Future<Result<ServiceOrder>> Function(int id)? onUndoClose;
  Future<Result<ServiceOrder>> Function(int id, bool urgency)? onSetUrgency;
  Future<Result<ServiceOrder>> Function(
    int id,
    bool revision,
    int? originOrderId,
  )?
  onSetRevision;
  Future<Result<AccessoriesResult>> Function(String? query, int? typeId)?
  onSearchAccessories;
  Future<Result<void>> Function(InputPayment payment)? onCreatePayment;
  Future<Result<void>> Function(InputCustomerContact contact)? onCreateContact;
  Future<Result<void>> Function(int contactId, InputCustomerContact contact)?
  onUpdateContact;
  Future<Result<void>> Function(int contactId)? onMarkContactSent;

  /// Sem handler, o template responde como indisponível (o app trata como
  /// desabilitado), para os testes que não exercitam notificações.
  Future<Result<NotificationTemplate>> Function(String key)?
  onGetNotificationTemplate;

  /// Último `notification` enviado em [changeStatus].
  StatusChangeNotification? lastStatusNotification;

  @override
  Future<Result<ServiceOrder>> open(
    CreateServiceOrderInput input, {
    required String idempotencyKey,
  }) => onOpen!(input, idempotencyKey);

  @override
  Future<Result<Page<ServiceOrderSummary>>> list(ServiceOrderQuery query) =>
      onList!(query);

  @override
  Future<Result<DeviceStatistics>> getStatistics() => onGetStatistics!();

  @override
  Future<Result<ServiceOrder>> getById(int id) => onGetById!(id);

  @override
  Future<Result<ServiceOrder>> update(int id, UpdateServiceOrderInput input) =>
      onUpdate!(id, input);

  @override
  Future<Result<ServiceOrder>> correctDepartureDate(
    int id,
    DateTime departureDate,
  ) => onCorrectDepartureDate!(id, departureDate);

  @override
  Future<Result<ServiceOrder>> changeStatus(
    int id,
    StatusEnum status, {
    StatusChangeNotification? notification,
  }) {
    lastStatusNotification = notification;
    return onChangeStatus!(id, status);
  }

  @override
  Future<Result<void>> markContactSent(int contactId) =>
      onMarkContactSent!(contactId);

  @override
  Future<Result<NotificationTemplate>> getNotificationTemplate(String key) =>
      onGetNotificationTemplate?.call(key) ??
      Future.value(const Err(NetworkFailure()));

  @override
  Future<Result<ServiceOrder>> undoClose(int id) => onUndoClose!(id);

  @override
  Future<Result<ServiceOrder>> setUrgency(int id, {required bool urgency}) =>
      onSetUrgency!(id, urgency);

  @override
  Future<Result<ServiceOrder>> setRevision(
    int id, {
    required bool revision,
    int? originOrderId,
  }) => onSetRevision!(id, revision, originOrderId);

  @override
  Future<Result<AccessoriesResult>> searchAccessories({
    String? query,
    int? typeId,
  }) => onSearchAccessories!(query, typeId);

  @override
  Future<Result<void>> createPayment(InputPayment payment) =>
      onCreatePayment!(payment);

  @override
  Future<Result<void>> createContact(InputCustomerContact contact) =>
      onCreateContact!(contact);

  @override
  Future<Result<void>> updateContact(
    int contactId,
    InputCustomerContact contact,
  ) => onUpdateContact!(contactId, contact);
}

class FakeCustomerDeviceRepository extends Fake
    implements CustomerDeviceRepository {
  Future<Result<List<CustomerDeviceSummary>>> Function(int customerId)?
  onListByCustomer;
  Future<Result<CustomerDeviceDetail>> Function(int id)? onGetById;
  Future<Result<CustomerDeviceDetail>> Function(
    CreateCustomerDeviceInput input,
  )?
  onCreate;
  Future<Result<CustomerDeviceDetail>> Function(
    int id,
    UpdateCustomerDeviceInput input,
  )?
  onUpdate;
  Future<Result<CustomerDeviceDetail>> Function(
    int targetId,
    MergeCustomerDevicesInput input,
  )?
  onMerge;
  Future<Result<Page<DuplicateCandidateGroup>>> Function(int page, int size)?
  onFindDuplicateCandidates;
  Future<Result<Page<CustomerLookupItem>>> Function(
    String? query,
    int page,
    int size,
  )?
  onLookupCustomers;

  @override
  Future<Result<List<CustomerDeviceSummary>>> listByCustomer(int customerId) =>
      onListByCustomer!(customerId);

  @override
  Future<Result<CustomerDeviceDetail>> getById(int id) => onGetById!(id);

  @override
  Future<Result<CustomerDeviceDetail>> create(
    CreateCustomerDeviceInput input,
  ) => onCreate!(input);

  @override
  Future<Result<CustomerDeviceDetail>> update(
    int id,
    UpdateCustomerDeviceInput input,
  ) => onUpdate!(id, input);

  @override
  Future<Result<CustomerDeviceDetail>> merge(
    int targetId,
    MergeCustomerDevicesInput input,
  ) => onMerge!(targetId, input);

  @override
  Future<Result<Page<DuplicateCandidateGroup>>> findDuplicateCandidates({
    int page = 0,
    int size = 20,
  }) => onFindDuplicateCandidates!(page, size);

  @override
  Future<Result<Page<CustomerLookupItem>>> lookupCustomers({
    String? query,
    int page = 0,
    int size = 20,
  }) => onLookupCustomers!(query, page, size);
}
