import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/catalog_api.dart';
import '../support/new_device.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f28_catalog_similar_use_existing.yaml`.
void main() {
  appTest('a misspelled brand offers the existing one', (app) async {
    const brand = Scenario.catElectroluxBrand;
    const model = Scenario.catElectroluxModel;
    const type = Scenario.catElectroluxType;
    await app.openNewDevice(
      'Paula Catalogo',
      Scenario.catUseCustomer,
      'Lavadora',
      type,
    );
    final api = await CatalogApi.signIn();
    final brands = await api.brands();
    final models = await api.models(type, brand);

    await app.type('newOrder.newDeviceBrand', 'Eletroluxx');
    // A opção já aparece no meio da digitação ("Eletr"): espera o nome completo.
    await app.seeShown(RegExp(r'.*"Eletroluxx"'));
    await app.tapId('newOrder.newDeviceBrand.create');
    await app.see(app.id('newOrder.similarDialog'));
    await app.see(app.id('newOrder.similarDialog.option.$brand'));
    await app.seeMatch('(?s).*Electrolux.*1 aparelho.*');
    await app.tapId('newOrder.similarDialog.option.$brand');
    await app.see(app.id('newOrder.newDeviceBrand.clear'));
    await app.type('newOrder.newDeviceModel', 'LTE12');
    await app.tapId('newOrder.newDeviceModel.$model');
    await app.saveNewDevice('grafite', 'Nao centrifuga');

    expect(CatalogApi.created(brands, await api.brands()), isEmpty);
    expect(CatalogApi.created(models, await api.models(type, brand)), isEmpty);
    final device = await api.onlyDevice(Scenario.catUseCustomer);
    expect('${device['typeId']}', type);
    expect('${device['brandId']}', brand);
    expect('${device['modelId']}', model);
  });
}
