import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_section.dart';

void main() {
  group('OrderDetailsSection', () {
    test('lê ?section=photos da rota', () {
      expect(
        OrderDetailsSection.fromUri(
          Uri.parse('/service-orders/9?section=photos'),
        ),
        OrderDetailsSection.photos,
      );
    });

    test('sem parâmetro ou com valor desconhecido não abre seção', () {
      expect(
        OrderDetailsSection.fromUri(Uri.parse('/service-orders/9')),
        isNull,
      );
      expect(
        OrderDetailsSection.fromUri(Uri.parse('/service-orders/9?section=x')),
        isNull,
      );
    });
  });
}
