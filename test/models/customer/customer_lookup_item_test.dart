import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';

void main() {
  group('CustomerLookupItem.fromJson', () {
    test('reads the customer notes from the lookup payload', () {
      final item = CustomerLookupItem.fromJson({
        'customerId': 10,
        'name': 'Maria Silva',
        'cpf': '52998224725',
        'primaryPhone': '11999990000',
        'notes': 'Prefere contato por WhatsApp',
        'matchedBy': 'CUSTOMER',
      });

      expect(item.notes, 'Prefere contato por WhatsApp');
    });

    test('keeps notes null when the lookup payload has none', () {
      final item = CustomerLookupItem.fromJson({
        'customerId': 10,
        'name': 'Maria Silva',
        'matchedBy': 'CUSTOMER',
      });

      expect(item.notes, isNull);
    });
  });
}
