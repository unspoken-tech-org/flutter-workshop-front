import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_detail.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';

class CustomerDeviceService {
  CustomerDeviceService(this._api);

  final ApiClient _api;

  Future<Result<List<CustomerDeviceSummary>>> listByCustomer(int customerId) {
    return _api.send(
      (dio) => dio.get<dynamic>('/v1/customers/$customerId/devices'),
      decode: (data) => parseList(data, CustomerDeviceSummary.fromJson),
    );
  }

  Future<Result<CustomerDeviceDetail>> findById(int id) {
    return _api.send(
      (dio) => dio.get<dynamic>('/v1/customer-devices/$id'),
      decode: (data) => CustomerDeviceDetail.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<CustomerDeviceDetail>> create(CreateCustomerDeviceInput input) {
    return _api.send(
      (dio) => dio.post<dynamic>('/v1/customer-devices', data: input.toJson()),
      expectedStatus: {200, 201},
      decode: (data) => CustomerDeviceDetail.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<CustomerDeviceDetail>> update(
    int id,
    UpdateCustomerDeviceInput input,
  ) {
    return _api.send(
      (dio) =>
          dio.patch<dynamic>('/v1/customer-devices/$id', data: input.toJson()),
      decode: (data) => CustomerDeviceDetail.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<CustomerDeviceDetail>> merge(
    int targetId,
    MergeCustomerDevicesInput input,
  ) {
    return _api.send(
      (dio) => dio.post<dynamic>(
        '/v1/customer-devices/$targetId/merge',
        data: input.toJson(),
      ),
      decode: (data) => CustomerDeviceDetail.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<Page<DuplicateCandidateGroup>>> findDuplicateCandidates({
    int page = 0,
    int size = 20,
  }) {
    return _api.send(
      (dio) => dio.get<dynamic>(
        '/v1/customer-devices/duplicate-candidates',
        queryParameters: {'page': page, 'size': size},
      ),
      decode: (data) => Page.fromJson(
        asJsonMap(data),
        (json) =>
            DuplicateCandidateGroup.fromJson(json as Map<String, dynamic>),
      ),
    );
  }

  Future<Result<Page<CustomerLookupItem>>> lookupCustomers({
    String? query,
    int page = 0,
    int size = 20,
  }) {
    return _api.send(
      (dio) => dio.get<dynamic>(
        '/v1/customers/lookup',
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          'page': page,
          'size': size,
        },
      ),
      decode: (data) => Page.fromJson(
        asJsonMap(data),
        (json) => CustomerLookupItem.fromJson(json as Map<String, dynamic>),
      ),
    );
  }
}
