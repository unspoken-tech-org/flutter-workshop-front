import 'package:flutter/foundation.dart';

import '../support/app_tester.dart';
import '../support/photos_api.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f2_order_photos_gallery.yaml`.
void main() {
  appTest('browses, downloads and deletes an order photo', (app) async {
    await app.openOrder(Scenario.fotosOrder);

    await app.see(app.id('orderDetails.photos.counter'));
    await app.seeText('3/8');
    await app.see(
      app.id('orderDetails.photos.photo.${Scenario.fotosEntradaPhoto}'),
    );
    await app.see(
      app.id('orderDetails.photos.photo.${Scenario.fotosDefeitoPhoto}'),
    );
    await app.see(
      app.id('orderDetails.photos.photo.${Scenario.fotosProntoPhoto}'),
    );

    // Opens the viewer on the PRONTO photo: download, delete and close actions.
    await app.tapId('orderDetails.photos.photo.${Scenario.fotosProntoPhoto}');
    await app.see(app.id('orderDetails.photos.viewer.download'));
    await app.see(app.id('orderDetails.photos.viewer.delete'));
    await app.see(app.id('orderDetails.photos.viewer.close'));
    await app.tapId('orderDetails.photos.viewer.download');
    // On Linux the viewer confirms where the file was saved; on the web the
    // browser owns the download and there is no in-app notice.
    if (!kIsWeb) {
      await app.see(app.id('orderDetails.photos.viewer.notice'));
      await app.seeText(
        RegExp('^Salvo em .*OS-${Scenario.fotosOrder}-PRONTO-1\\.webp\$'),
      );
    }

    // The storage contract behind the download: signed original and thumbnail.
    final api = await PhotosApi.signIn();
    await api.expectDownloadable(int.parse(Scenario.fotosProntoPhoto));

    // Deletes in the name of another technician, not the order's technician.
    await app.tapId('orderDetails.photos.viewer.delete');
    await app.see(app.id('orderDetails.photos.deleteDialog.confirm'));
    await app.tapId('orderDetails.photos.deleteDialog.technician');
    await app.tapId('orderDetails.photos.deleteDialog.technician.Carlos Silva');
    await app.tapId('orderDetails.photos.deleteDialog.confirm');
    await app.gone(app.id('orderDetails.photos.deleteDialog.confirm'));
    await app.tapId('orderDetails.photos.viewer.close');

    // Grid without PRONTO, counter 2/8 and the deletion trail.
    await app.seeText('2/8');
    app.absent(
      app.id('orderDetails.photos.photo.${Scenario.fotosProntoPhoto}'),
    );
    await app.tapId('orderDetails.photos.deletedToggle');
    await app.seeMatch('.*Pronto.*excluída por Carlos Silva.*');

    // The API proves the photo left the list and the trail recorded the author.
    await api.expectDeleted(
      photoId: int.parse(Scenario.fotosProntoPhoto),
      expectCount: 2,
      expectCategory: 'PRONTO',
      expectTech: 'Carlos Silva',
    );
  });
}
