import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_detail.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/services/customer_device/customer_device_service.dart';

class CustomerDeviceRepository {
  CustomerDeviceRepository(this._service);

  final CustomerDeviceService _service;

  Future<Result<List<CustomerDeviceSummary>>> listByCustomer(int customerId) =>
      _service.listByCustomer(customerId);

  Future<Result<CustomerDeviceDetail>> getById(int id) => _service.findById(id);

  Future<Result<CustomerDeviceDetail>> create(
    CreateCustomerDeviceInput input,
  ) => _service.create(input);

  Future<Result<CustomerDeviceDetail>> update(
    int id,
    UpdateCustomerDeviceInput input,
  ) => _service.update(id, input);

  Future<Result<CustomerDeviceDetail>> merge(
    int targetId,
    MergeCustomerDevicesInput input,
  ) => _service.merge(targetId, input);

  Future<Result<Page<DuplicateCandidateGroup>>> findDuplicateCandidates({
    int page = 0,
    int size = 20,
  }) => _service.findDuplicateCandidates(page: page, size: size);

  Future<Result<Page<CustomerLookupItem>>> lookupCustomers({
    String? query,
    int page = 0,
    int size = 20,
  }) => _service.lookupCustomers(query: query, page: page, size: size);
}
