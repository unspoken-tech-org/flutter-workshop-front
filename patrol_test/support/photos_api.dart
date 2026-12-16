import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenario.dart';

/// Checks the photo storage/API contract behind the order photos gallery, as
/// `workshop-e2e-stack/flows/scripts/photos_state.js` does.
class PhotosApi {
  PhotosApi._(this._dio);

  final Dio _dio;

  static Future<PhotosApi> signIn() async {
    final dio = Dio(BaseOptions(baseUrl: Scenario.photosApiUrl));
    final auth = await dio.post<Map<String, dynamic>>(
      '/api/auth/token',
      data: {'appVersion': 'e2e-photos-check'},
      options: Options(headers: {'X-API-Key': Scenario.photosApiKey}),
    );
    dio.options.headers['Authorization'] =
        'Bearer ${auth.data!['accessToken']}';
    return PhotosApi._(dio);
  }

  Future<Map<String, dynamic>> _listing() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v1/service-orders/${Scenario.fotosOrder}/photos',
    );
    return response.data!;
  }

  /// The signed original URL responds with the exact image; the thumbnail the
  /// gallery loads also responds.
  Future<void> expectDownloadable(int photoId) async {
    final list = await _listing();
    final items = (list['items'] as List).cast<Map<String, dynamic>>();
    final matching = items.where((item) => item['id'] == photoId).toList();
    expect(matching, hasLength(1), reason: 'photo $photoId is in the listing');
    final photo = matching.single;

    final storage = Dio();
    final download = await storage.get<List<int>>(
      photo['url'] as String,
      options: Options(responseType: ResponseType.bytes),
    );
    expect(download.statusCode, 200);
    final contentType = download.headers
        .value('content-type')
        ?.split(';')
        .first
        .trim()
        .toLowerCase();
    expect(contentType, 'image/webp');
    expect(download.headers.value('content-length'), '${photo['sizeBytes']}');

    final thumbnail = await storage.get<List<int>>(
      photo['thumbnailUrl'] as String,
      options: Options(responseType: ResponseType.bytes),
    );
    expect(thumbnail.statusCode, 200);
  }

  /// The deleted photo left the list and the deletion trail records its
  /// category and the technician who deleted it.
  Future<void> expectDeleted({
    required int photoId,
    required int expectCount,
    required String expectCategory,
    required String expectTech,
  }) async {
    final list = await _listing();
    final items = (list['items'] as List).cast<Map<String, dynamic>>();
    expect(
      items.any((item) => item['id'] == photoId),
      isFalse,
      reason: 'photo $photoId left the listing',
    );
    expect('${list['count']}', '$expectCount');
    final deletions = ((list['deletions'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    expect(deletions, isNotEmpty, reason: 'deletion trail');
    final deletion = deletions.first;
    expect(deletion['category'], expectCategory);
    expect(
      (deletion['technician'] as Map<String, dynamic>?)?['name'],
      expectTech,
    );
  }
}
