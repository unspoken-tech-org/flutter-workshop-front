import '../support/app_tester.dart';

/// The app and the API must agree on the sort field names: the API falls back
/// to another order, without an error, when it does not know the field.
void main() {
  appTest('sorts the customers by name and by code', (app) async {
    // Base seed. By name: Ana, João, Lucas, Maria and Pedro; Érica (5) is left
    // out because her place depends on how the database sorts accents. Other
    // tests of the group may add customers, which the order check ignores.
    List<String> cards(List<int> ids) => [
      for (final id in ids) 'customersList.card.$id',
    ];

    await app.openCustomers();
    await app.seeInOrder(cards([1, 2, 6, 3, 4]));

    await app.tapId('customersList.sort.id');
    await app.seeInOrder(cards([1, 2, 3, 4, 5, 6]));

    await app.tapId('customersList.sort.id');
    await app.seeInOrder(cards([6, 5, 4, 3, 2, 1]));

    await app.tapId('customersList.sort.name');
    await app.seeInOrder(cards([1, 2, 6, 3, 4]));
  });
}
