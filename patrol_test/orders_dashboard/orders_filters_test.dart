import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_orders_filters.yaml`.
///
/// The filters cover the list, so each total is checked with them closed.
void main() {
  appTest('filters the orders by status, urgency, revision, date, type and '
      'brand', (app) async {
    await app.openOrders();

    await app.openFilters();
    await app.tapId('ordersList.panel.statusChip.NOVO');
    await app.pick('ordersList.panel.brand', Scenario.filterBrand);
    await app.pick('ordersList.panel.type', Scenario.filterType);
    await app.closeFilters(Scenario.filterStatusNew);

    await app.openFilters();
    await app.tapId('ordersList.panel.statusChip.PRONTO');
    await app.closeFilters(Scenario.filterStatusMulti);

    await app.openFilters();
    await app.tapId('ordersList.panel.statusChip.NOVO');
    await app.tapId('ordersList.panel.statusChip.PRONTO');
    await app.closeFilters(Scenario.filterBrandTotal);

    await app.openFilters();
    await app.tapId('ordersList.panel.urgency');
    await app.closeFilters(Scenario.filterUrgencyTotal);

    await app.openFilters();
    await app.tapId('ordersList.panel.urgency');
    await app.tapId('ordersList.panel.revision');
    await app.closeFilters(Scenario.filterRevisionTotal);

    await app.openFilters();
    await app.tapId('ordersList.panel.revision');
    await app.tapId('ordersList.panel.entryDate');
    await app.tap(app.label(AppTester.whole(Scenario.filterRangeStart)));
    await app.tap(app.label(AppTester.whole(Scenario.filterRangeEnd)));
    await app.tap(app.text('OK'));
    await app.closeFilters(Scenario.filterRangeCount);

    await app.openFilters();
    await app.tapId('ordersList.filter.clear');
    await app.seeLabel('Filtros (0)');
    await app.tapId('ordersList.sideSheet.close');
    await app.seeText('Ordens de serviço');
  });
}
