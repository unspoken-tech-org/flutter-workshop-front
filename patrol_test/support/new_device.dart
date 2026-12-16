import 'app_tester.dart';

/// Steps of the new device form of a new order, as the catalog tests use it.
extension NewDevice on AppTester {
  /// Opens the new device form of [customerId] and picks the type [typeId].
  Future<void> openNewDevice(
    String customerName,
    String customerId,
    String typeName,
    String typeId,
  ) async {
    await searchNewOrder(customerName);
    await tapId('newOrder.customerCard.$customerId');
    await tapId('newOrder.openNewDeviceForm');
    await type('newOrder.newDeviceType', typeName);
    await tapId('newOrder.newDeviceType.$typeId');
  }

  /// With type, brand and model picked, sets the color (a key without accents
  /// or spaces) and the problem, and saves the order.
  Future<void> saveNewDevice(String color, String problem) async {
    await type('newOrder.newDeviceColors', color);
    await tapId('newOrder.newDeviceColors.$color');
    await tapId('newOrder.confirmNewDevice');
    await type('newOrder.problemInput', problem);
    await tapId('newOrder.submitOrderButton');
    await see(id('newOrder.dialogOpenOrder'));
  }
}
