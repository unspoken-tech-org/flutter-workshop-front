import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';
import 'package:flutter_workshop_front/services/service_order/service_order_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

Map<String, dynamic> _orderJson({
  int id = 42,
  List<String> warnings = const [],
}) => {
  'id': id,
  'code': 'OS-$id',
  'status': 'NOVO',
  'problem': 'Não liga',
  'budgetFee': 50.0,
  'serviceValue': 0.0,
  'budgetFeeCollected': false,
  'urgency': false,
  'revision': false,
  'warrantyDays': 90,
  'inWarranty': false,
  'entryDate': '2026-11-20T10:00:00',
  'canUndoClose': false,
  'accessories': <dynamic>[],
  'customerDevice': {
    'id': 10,
    'code': 'AP-10',
    'type': 'TV',
    'brand': 'Samsung',
    'model': 'UN50',
    'colors': ['Preto'],
  },
  'customer': {'id': 5, 'name': 'Maria', 'phones': <dynamic>[]},
  'payments': <dynamic>[],
  'customerContacts': <dynamic>[],
  'history': <dynamic>[],
  'otherOrdersOfSameDevice': <dynamic>[],
  'otherCustomerDevices': <dynamic>[],
  'warnings': warnings,
};

ResponseBody _jsonResponse(Object data, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, Object?> _statisticsJson({bool withAlerts = true}) {
  Map<String, Object?> count(int total) => {'total': total, 'lastMonth': 0};
  return {
    'NOVO': count(0),
    'AGUARDANDO': count(0),
    'EM_ANDAMENTO': count(0),
    'PRONTO': count(3),
    'ENTREGUE': count(0),
    'DESCARTADO': count(0),
    'REVISAO': count(0),
    'URGENTE': count(0),
    'last_viewed_devices': const <Object?>[],
    if (withAlerts)
      'operationalAlerts': {
        'readyAwaitingPickupCount': 2,
        'withoutContactCount': 1,
        'withoutContactWaitingCount': 1,
        'withoutContactNotApprovedCount': 0,
        'averageRepairDays': 4.2,
        'averageRepairDaysByDeviceType': const <Object?>[],
        'thresholds': {
          'readyDays': 7,
          'noContactDays': 5,
          'discardNoticeDays': 180,
        },
      },
  };
}

void main() {
  group('ServiceOrderService', () {
    test('open sends Idempotency-Key header and parses warnings', () async {
      final adapter = StubHttpClientAdapter.json(
        status: 201,
        data: _orderJson(warnings: ['warranty.expired']),
      );
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      final result = await service.open(
        const CreateServiceOrderInput(
          customerDeviceId: 10,
          problem: 'Não liga',
          revision: true,
        ),
        idempotencyKey: 'key-123',
      );

      expect(adapter.requests.single.headers['Idempotency-Key'], 'key-123');
      expect(result, isA<Ok<ServiceOrder>>());
      final order = (result as Ok<ServiceOrder>).value;
      expect(order.id, 42);
      expect(order.hasWarrantyExpiredWarning, isTrue);
    });

    test('patch sends only editable fields and maps 409 conflict', () async {
      final adapter = StubHttpClientAdapter.json(
        status: 409,
        data: {
          'code': 'service-order.revision-not-chargeable',
          'detail': 'Revisão não pode ter valores',
        },
      );
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      final result = await service.patch(
        42,
        const UpdateServiceOrderInput(problem: 'Atualizado'),
      );

      expect(result, isA<Err<ServiceOrder>>());
      final failure = (result as Err<ServiceOrder>).failure;
      expect(failure, isA<ConflictFailure>());
      expect(
        (failure as ConflictFailure).code,
        'service-order.revision-not-chargeable',
      );
    });

    test('list and search share the consolidated endpoint', () async {
      final adapter = StubHttpClientAdapter((req) async {
        return _jsonResponse({
          'content': <dynamic>[],
          'last': true,
          'totalPages': 0,
          'totalElements': 0,
          'size': 15,
          'number': 0,
        });
      });
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      final listRes = await service.list(const ServiceOrderQuery());
      final searchRes = await service.search(
        const ServiceOrderQuery(q: 'AP-10'),
      );

      expect(listRes, isA<Ok<dynamic>>());
      expect(searchRes, isA<Ok<dynamic>>());
      expect(adapter.requests[0].path, '/v1/service-orders');
      expect(adapter.requests[1].path, '/v1/service-orders');
      expect(adapter.requests[1].queryParameters['q'], 'AP-10');
    });

    test('changeStatus, undoClose, setUrgency, setRevision succeed', () async {
      final adapter = StubHttpClientAdapter.json(data: _orderJson());
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      expect(
        await service.changeStatus(42, StatusEnum.inProgress),
        isA<Ok<ServiceOrder>>(),
      );
      expect(await service.undoClose(42), isA<Ok<ServiceOrder>>());
      expect(
        await service.setUrgency(42, urgency: true),
        isA<Ok<ServiceOrder>>(),
      );
      expect(
        await service.setRevision(42, revision: true, originOrderId: 10),
        isA<Ok<ServiceOrder>>(),
      );
    });

    test(
      'changeStatus envia os campos de notificação ao ir para PRONTO',
      () async {
        final adapter = StubHttpClientAdapter.json(data: _orderJson());
        final service = ServiceOrderService(ApiClient(testDio(adapter)));

        final result = await service.changeStatus(
          42,
          StatusEnum.ready,
          notification: const StatusChangeNotification(
            notifyCustomer: true,
            notifyPhoneId: 3,
            customMessage: 'Pode retirar hoje.',
          ),
        );

        expect(result, isA<Ok<ServiceOrder>>());
        final request = adapter.requests.single;
        expect(request.path, '/v1/service-orders/42/status');
        expect(request.data, {
          'status': 'PRONTO',
          'notifyCustomer': true,
          'notifyPhoneId': 3,
          'customMessage': 'Pode retirar hoje.',
        });
      },
    );

    test('changeStatus sem notificação mantém o payload anterior', () async {
      final adapter = StubHttpClientAdapter.json(data: _orderJson());
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      await service.changeStatus(42, StatusEnum.ready);

      expect(adapter.requests.single.data, {'status': 'PRONTO'});
    });

    test('searchAccessories parses results and suggestions', () async {
      final adapter = StubHttpClientAdapter.json(
        data: {
          'results': [
            {'id': 1, 'name': 'Controle'},
          ],
          'suggestions': [
            {'id': 2, 'name': 'Cabo de força'},
          ],
        },
      );
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      final res = await service.searchAccessories(query: 'con', typeId: 1);
      expect(res, isA<Ok<AccessoriesResult>>());
      final value = (res as Ok<AccessoriesResult>).value;
      expect(value.results.length, 1);
      expect(value.suggestions.length, 1);
    });
  });

  group('ServiceOrderService operational alerts (WORKS-12)', () {
    test('statistics decodes the additive operationalAlerts object', () async {
      final adapter = StubHttpClientAdapter.json(data: _statisticsJson());
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      final result = await service.statistics();

      expect(result, isA<Ok<DeviceStatistics>>());
      final statistics = (result as Ok<DeviceStatistics>).value;
      expect(statistics.operationalAlerts?.readyAwaitingPickupCount, 2);
      expect(statistics.operationalAlerts?.averageRepairDays, 4.2);
      expect(adapter.requests.single.path, '/v1/service-orders/statistics');
    });

    test('statistics keeps operationalAlerts null on old responses', () async {
      final adapter = StubHttpClientAdapter.json(
        data: _statisticsJson(withAlerts: false),
      );
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      final result = await service.statistics();

      expect(result, isA<Ok<DeviceStatistics>>());
      expect((result as Ok<DeviceStatistics>).value.operationalAlerts, isNull);
    });

    test('list sends the alert filter as a query parameter', () async {
      final adapter = StubHttpClientAdapter.json(
        data: {
          'content': const <Object?>[],
          'last': true,
          'totalPages': 0,
          'totalElements': 0,
          'size': 12,
          'number': 0,
          'numberOfElements': 0,
          'first': true,
          'empty': true,
        },
      );
      final service = ServiceOrderService(ApiClient(testDio(adapter)));

      await service.list(
        const ServiceOrderQuery(
          alert: ServiceOrderAlert.withoutContact,
          size: 12,
        ),
      );

      expect(
        adapter.requests.single.queryParameters['alert'],
        'WITHOUT_CONTACT',
      );
      expect(adapter.requests.single.path, '/v1/service-orders');
    });
  });
}
