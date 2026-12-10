import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_form_guard.dart';

void main() {
  group('NewOrderFormGuard', () {
    test('sem passo montado não há nada a perder', () {
      expect(NewOrderFormGuard().hasInput, isFalse);
    });

    test('consulta o detector registrado a cada leitura', () {
      final guard = NewOrderFormGuard();
      var typed = false;
      bool hasInput() => typed;

      guard.attach(hasInput);
      expect(guard.hasInput, isFalse);

      typed = true;
      expect(guard.hasInput, isTrue);
    });

    test('detach do próprio detector limpa o registro', () {
      final guard = NewOrderFormGuard();
      bool hasInput() => true;

      guard.attach(hasInput);
      guard.detach(hasInput);

      expect(guard.hasInput, isFalse);
    });

    test(
      'detach de um detector antigo não apaga o do passo novo (troca de passo)',
      () {
        final guard = NewOrderFormGuard();
        bool oldStep() => false;
        bool newStep() => true;

        // O passo novo monta antes de o antigo ser descartado.
        guard.attach(oldStep);
        guard.attach(newStep);
        guard.detach(oldStep);

        expect(guard.hasInput, isTrue);
      },
    );
  });
}
