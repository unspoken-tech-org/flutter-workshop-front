import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenario.dart';

/// Reads from the API (not from the screen) what the catalog tests saved.
///
/// Port of `workshop-e2e-stack/flows/scripts/catalog_state.js`: take a [snapshot]
/// before the journey and compare after it.
class CatalogApi {
  CatalogApi._(this._dio);

  final Dio _dio;

  static Future<CatalogApi> signIn() async {
    final dio = Dio(BaseOptions(baseUrl: Scenario.catApiUrl));
    final auth = await dio.post<Map<String, dynamic>>(
      '/api/auth/token',
      data: {'appVersion': 'e2e-catalog-check'},
      options: Options(headers: {'X-API-Key': Scenario.catApiKey}),
    );
    dio.options.headers['Authorization'] =
        'Bearer ${auth.data!['accessToken']}';
    return CatalogApi._(dio);
  }

  /// Brand names by id.
  Future<Map<int, String>> brands() async {
    final response = await _dio.get<List<dynamic>>('/v1/brand');
    return {
      for (final brand in response.data!.cast<Map<String, dynamic>>())
        brand['idBrand'] as int: brand['brand'] as String,
    };
  }

  /// Model names by id of every model of [brandId], in any type.
  Future<Map<int, String>> models(String typeId, String brandId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/v1/model/search',
      data: {
        'typeId': int.parse(typeId),
        'brandId': int.parse(brandId),
        'includeOtherTypes': true,
        'page': 0,
        'size': 50,
      },
    );
    final page = response.data!;
    final content = (page['content'] as List).cast<Map<String, dynamic>>();
    expect(content, hasLength(page['totalElements']), reason: 'models page');
    return {
      for (final model in content)
        model['idModel'] as int: model['model'] as String,
    };
  }

  /// The only device of [customerId], as the API returns it.
  Future<Map<String, dynamic>> onlyDevice(String customerId) async {
    final customer = await _dio.get<Map<String, dynamic>>(
      '/v1/customer/$customerId',
    );
    final devices = (customer.data!['customerDevices'] as List)
        .cast<Map<String, dynamic>>();
    expect(devices, hasLength(1), reason: 'devices of the customer');
    final device = await _dio.get<Map<String, dynamic>>(
      '/v1/customer-devices/${devices.single['deviceId']}',
    );
    return device.data!;
  }

  /// Names in [after] that were not in [before], sorted.
  static List<String> created(
    Map<int, String> before,
    Map<int, String> after,
  ) => [
    for (final MapEntry(:key, :value) in after.entries)
      if (!before.containsKey(key)) value,
  ]..sort();
}
