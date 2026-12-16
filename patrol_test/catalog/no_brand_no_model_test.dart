import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/catalog_api.dart';
import '../support/new_device.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f28_catalog_no_brand_no_model.yaml`.
void main() {
  appTest('"Sem marca" and "Sem modelo" save without asking', (app) async {
    await app.openNewDevice(
      'Sonia Catalogo',
      Scenario.catNoneCustomer,
      'Lavadora',
      Scenario.catElectroluxType,
    );
    final api = await CatalogApi.signIn();
    final brands = await api.brands();

    await app.tapId('newOrder.noBrand');
    await app.see(app.id('newOrder.newDeviceBrand.clear'));
    await app.tapId('newOrder.noModel');
    await app.see(app.id('newOrder.newDeviceModel.clear'));
    app.absent(app.id('newOrder.similarDialog'));
    await app.saveNewDevice('grafite', 'Sem etiqueta');

    expect(CatalogApi.created(brands, await api.brands()), ['sem marca']);
    final device = await api.onlyDevice(Scenario.catNoneCustomer);
    expect(device['brandName'], 'sem marca');
    expect(device['modelName'], 's/modelo');
  });
}
