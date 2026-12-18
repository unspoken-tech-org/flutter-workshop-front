import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_tester.dart';
import 'scenario.dart';

/// Steps of the label scan of a new order. The app runs with the fake label
/// camera (`WORKSHOP_FAKE_LABEL_CAMERA`): the shutter sends the fixture the
/// group chose (`WORKSHOP_FAKE_LABEL_FIXTURE`) to the API `FakeLabelExtractor`.
extension LabelScan on AppTester {
  /// Opens the new device form of [customerId], found by [customerName].
  Future<void> openNewDeviceForm(String customerName, String customerId) async {
    await searchNewOrder(customerName);
    await tapId('newOrder.customerCard.$customerId');
    await tapId('newOrder.openNewDeviceForm');
    await see(id('newOrder.scanLabel'));
  }

  /// Opens the fake camera and waits for the shutter.
  Future<void> openLabelCamera() async {
    await tapId('newOrder.scanLabel');
    await see(id('labelCamera.shutter'));
  }

  /// Takes the photo: the fixture goes to the API right away.
  Future<void> scanLabel() async {
    await openLabelCamera();
    await tapId('labelCamera.shutter');
    await gone(id('labelCamera.shutter'));
    await gone(id('labelScan.reading'));
  }

  /// With step 2 open, writes the problem, saves and opens the order.
  Future<void> submitOrder(String problem) async {
    await type('newOrder.problemInput', problem);
    await tapId('newOrder.submitOrderButton');
    await tapId('newOrder.dialogOpenOrder');
    await see(id('orderDetails.status'));
  }

  /// Taps the input of the autocomplete [identifier] (not the quick option
  /// below it), as a touch that focuses it.
  Future<void> touchField(String identifier) => tap(
    find.descendant(of: id(identifier), matching: find.byType(EditableText)),
  );

  /// The text the dropdown [identifier] shows.
  Finder dropdownShows(String identifier, String label) =>
      find.descendant(of: id(identifier), matching: text(label));
}

/// Reads from the API (not from the screen) what the label scan tests saved.
class LabelScanApi {
  LabelScanApi._(this._dio);

  final Dio _dio;

  static Future<LabelScanApi> signIn() async {
    final dio = Dio(BaseOptions(baseUrl: Scenario.lsApiUrl));
    final auth = await dio.post<Map<String, dynamic>>(
      '/api/auth/token',
      data: {'appVersion': 'e2e-label-scan-check'},
      options: Options(headers: {'X-API-Key': Scenario.lsApiKey}),
    );
    dio.options.headers['Authorization'] =
        'Bearer ${auth.data!['accessToken']}';
    return LabelScanApi._(dio);
  }

  /// The physical device [deviceId] (`GET /v1/customer-devices/{id}`).
  Future<Map<String, dynamic>> device(String deviceId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v1/customer-devices/$deviceId',
    );
    return response.data!;
  }

  /// Ids of the physical devices of [customerId].
  Future<List<int>> deviceIds(String customerId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v1/customer/$customerId',
    );
    final orders = (response.data!['customerDevices'] as List)
        .cast<Map<String, dynamic>>();
    final ids = <int>{};
    for (final order in orders) {
      final details = await this.order('${order['deviceId']}');
      ids.add((details['customerDevice'] as Map<String, dynamic>)['id'] as int);
    }
    return ids.toList()..sort();
  }

  /// The only order of [customerId], as `GET /v1/service-orders/{id}` returns.
  Future<Map<String, dynamic>> onlyOrder(String customerId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v1/customer/$customerId',
    );
    final orders = (response.data!['customerDevices'] as List)
        .cast<Map<String, dynamic>>();
    expect(orders, hasLength(1), reason: 'orders of the customer');
    return order('${orders.single['deviceId']}');
  }

  /// `GET /v1/service-orders/{id}`.
  Future<Map<String, dynamic>> order(String orderId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v1/service-orders/$orderId',
    );
    return response.data!;
  }
}
