import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/catalog_api.dart';
import '../support/new_device.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f28_catalog_model_other_type.yaml`.
void main() {
  appTest('offers a model used in another type', (app) async {
    const brand = Scenario.catPanasonicBrand;
    const model = Scenario.catPanasonicModel;
    const type = Scenario.catOvenType;
    await app.openNewDevice(
      'Rosa Catalogo',
      Scenario.catOtherCustomer,
      'Forno de bancada',
      type,
    );
    final api = await CatalogApi.signIn();
    final brands = await api.brands();
    final models = await api.models(type, brand);

    await app.type('newOrder.newDeviceBrand', 'Panasonic');
    await app.tapId('newOrder.newDeviceBrand.$brand');
    await app.see(app.id('newOrder.newDeviceBrand.clear'));
    await app.type('newOrder.newDeviceModel', 'NC88');
    await app.see(app.id('newOrder.newDeviceModel.$model'));
    await app.seeMatch('(?s).*Usado em Cafeteira.*');
    await app.tapId('newOrder.newDeviceModel.$model');
    await app.saveNewDevice('grafite', 'Nao aquece');

    expect(CatalogApi.created(brands, await api.brands()), isEmpty);
    expect(CatalogApi.created(models, await api.models(type, brand)), isEmpty);
    final device = await api.onlyDevice(Scenario.catOtherCustomer);
    expect('${device['typeId']}', type);
    expect('${device['brandId']}', brand);
    expect('${device['modelId']}', model);
  });
}
