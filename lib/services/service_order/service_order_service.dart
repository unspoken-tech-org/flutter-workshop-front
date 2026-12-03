import 'package:dio/dio.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';

class ServiceOrderService {
  ServiceOrderService(this._api);

  final ApiClient _api;

  Future<Result<ServiceOrder>> open(
    CreateServiceOrderInput input, {
    required String idempotencyKey,
  }) {
    return _api.send(
      (dio) => dio.post<dynamic>(
        '/v1/service-orders',
        data: input.toJson(),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      expectedStatus: {200, 201},
      decode: (data) => ServiceOrder.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<Page<ServiceOrderSummary>>> list(ServiceOrderQuery query) {
    return _api.send(
      (dio) => dio.get<dynamic>(
        '/v1/service-orders',
        queryParameters: query.toQueryParameters(),
      ),
      decode: (data) => Page.fromJson(
        asJsonMap(data),
        (json) => ServiceOrderSummary.fromJson(json as Map<String, dynamic>),
      ),
    );
  }

  Future<Result<Page<ServiceOrderSummary>>> search(ServiceOrderQuery query) {
    return _api.send(
      (dio) => dio.get<dynamic>(
        '/v1/service-orders',
        queryParameters: query.toQueryParameters(),
      ),
      decode: (data) => Page.fromJson(
        asJsonMap(data),
        (json) => ServiceOrderSummary.fromJson(json as Map<String, dynamic>),
      ),
    );
  }

  Future<Result<DeviceStatistics>> statistics() {
    return _api.send(
      (dio) => dio.get<dynamic>('/v1/service-orders/statistics'),
      decode: (data) => DeviceStatistics.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<ServiceOrder>> findById(int id) {
    return _api.send(
      (dio) => dio.get<dynamic>('/v1/service-orders/$id'),
      decode: (data) => ServiceOrder.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<ServiceOrder>> patch(int id, UpdateServiceOrderInput input) {
    return _api.send(
      (dio) =>
          dio.patch<dynamic>('/v1/service-orders/$id', data: input.toJson()),
      decode: (data) => ServiceOrder.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<ServiceOrder>> correctDepartureDate(
    int id,
    DateTime departureDate,
  ) {
    return _api.send(
      (dio) => dio.patch<dynamic>(
        '/v1/service-orders/$id/departure-date',
        data: {'departureDate': departureDate.toIso8601String()},
      ),
      decode: (data) => ServiceOrder.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<ServiceOrder>> changeStatus(
    int id,
    StatusEnum status, {
    StatusChangeNotification? notification,
  }) {
    return _api.send(
      (dio) => dio.patch<dynamic>(
        '/v1/service-orders/$id/status',
        data: {'status': status.dbName, ...?notification?.toJson()},
      ),
      decode: (data) => ServiceOrder.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<ServiceOrder>> undoClose(int id) {
    return _api.send(
      (dio) => dio.post<dynamic>('/v1/service-orders/$id/undo-close'),
      decode: (data) => ServiceOrder.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<ServiceOrder>> setUrgency(int id, {required bool urgency}) {
    return _api.send(
      (dio) => dio.patch<dynamic>(
        '/v1/service-orders/$id/urgency',
        data: {'urgency': urgency},
      ),
      decode: (data) => ServiceOrder.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<ServiceOrder>> setRevision(
    int id, {
    required bool revision,
    int? originOrderId,
  }) {
    return _api.send(
      (dio) => dio.patch<dynamic>(
        '/v1/service-orders/$id/revision',
        data: {
          'revision': revision,
          if (originOrderId != null) 'originOrderId': originOrderId,
        },
      ),
      decode: (data) => ServiceOrder.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<AccessoriesResult>> searchAccessories({
    String? query,
    int? typeId,
  }) {
    return _api.send(
      (dio) => dio.get<dynamic>(
        '/v1/accessories',
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          if (typeId != null) 'typeId': typeId,
        },
      ),
      decode: (data) => AccessoriesResult.fromJson(asJsonMap(data)),
    );
  }
}
