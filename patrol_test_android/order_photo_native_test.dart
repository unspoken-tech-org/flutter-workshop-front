import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../patrol_test/support/photos_api.dart';
import 'support/android.dart';

/// WORKS-172 (4/5): an order photo taken with the real Android camera app
/// (`image_picker` -> system camera on the emulator `virtualscene`), the real
/// `flutter_image_compress` (WebP + thumbnail) and the real upload to the
/// local S3 through `adb reverse tcp:7070`. The scenario order has 3 photos.
void main() {
  appTest('takes, compresses and uploads an order photo', (app) async {
    await app.openOrder(Scenario.fotosOrder);
    await app.see(app.id('orderDetails.photos.counter'));
    await app.seeText('3/8');
    if (app.id('orderDetails.photos.takePhoto').evaluate().isEmpty) {
      await app.tapId('orderDetails.photos.toggle');
    }
    await app.tapId('orderDetails.photos.takePhoto');
    await app.tapId('orderDetails.photos.sheet.category.DEFEITO');
    await app.tapId('orderDetails.photos.sheet.camera');

    // The system camera app: permission prompt (if any), shutter and done.
    // No Flutter frame is pumped while the camera app is on top.
    final mobile = app.$.platform.mobile;
    if (await mobile.isPermissionDialogVisible(
      timeout: const Duration(seconds: 8),
    )) {
      await mobile.grantPermissionWhenInUse();
    }
    await app.$.platform.android.takeCameraPhoto(
      timeout: const Duration(seconds: 30),
    );

    await app.waitFor(app.text('4/8'), timeout: const Duration(seconds: 90));
    app.absent(app.id('orderDetails.photos.uploadFailedNotice'));

    // The API lists the new photo; the original (WebP) and the thumbnail
    // come back from the S3 signed URLs.
    final dio = Dio(BaseOptions(baseUrl: Scenario.photosApiUrl));
    final auth = await dio.post<Map<String, dynamic>>(
      '/api/auth/token',
      data: {'appVersion': 'e2e-android-photo'},
      options: Options(headers: {'X-API-Key': Scenario.photosApiKey}),
    );
    dio.options.headers['Authorization'] =
        'Bearer ${auth.data!['accessToken']}';
    final listing = await dio.get<Map<String, dynamic>>(
      '/v1/service-orders/${Scenario.fotosOrder}/photos',
    );
    final items = (listing.data!['items'] as List).cast<Map<String, dynamic>>();
    final known = [
      Scenario.fotosEntradaPhoto,
      Scenario.fotosDefeitoPhoto,
      Scenario.fotosProntoPhoto,
    ];
    final added = items.where((p) => !known.contains('${p['id']}')).toList();
    expect(added, hasLength(1));
    expect(added.single['category'], 'DEFEITO');
    final api = await PhotosApi.signIn();
    await api.expectDownloadable(added.single['id'] as int);
    await app.see(app.id('orderDetails.photos.photo.${added.single['id']}'));
  });
}
