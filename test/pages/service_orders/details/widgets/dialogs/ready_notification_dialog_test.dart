import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/ready_notification_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

void main() {
  testWidgets(
    'modal PRONTO exibe badges sem chaves, permite remover/inserir e renderiza variáveis ao confirmar',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1200, 900));
      StatusChangeNotification? result;
      const variables = NotificationTemplateVariables(
        customer: 'Maria Silva',
        order: '1001',
        device: 'Televisor Samsung',
        amount: Money.fromCents(20000),
        balance: Money.fromCents(15000),
      );
      const templateBody = 'Olá {cliente}, sua OS #{os} está pronta!';
      final rendered = variables.applyTo(templateBody);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await ReadyNotificationDialog.show(
                    context,
                    orderId: 1001,
                    renderedMessage: rendered,
                    templateBody: templateBody,
                    variables: variables,
                    customerPhones: const [
                      CustomerPhones(
                        id: 1,
                        number: '11999998888',
                        isMain: true,
                      ),
                    ],
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.editMessage',
        ),
      );
      await tester.pumpAndSettle();

      // Chips de inserção sem chaves e badges removíveis dentro do editor.
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.placeholder.valor',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.messageInput.badge.0.cliente',
        ),
        findsOneWidget,
      );

      // Remove {cliente} pela badge e insere {valor}.
      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.messageInput.badge.0.cliente',
        ),
      );
      await tester.pump();
      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.placeholder.valor',
        ),
      );
      await tester.pump();

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.readyNotification.confirm'),
      );
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.notifyCustomer, isTrue);
      expect(result!.customMessage, contains('R\$ 200,00'));
      expect(result!.customMessage, isNot(contains('Maria Silva')));
    },
  );

  testWidgets(
    'modal PRONTO bloqueia o envio quando o WhatsApp está desconectado',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1200, 900));
      StatusChangeNotification? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await ReadyNotificationDialog.show(
                    context,
                    orderId: 1001,
                    renderedMessage: 'Sua OS está pronta!',
                    templateBody: 'Sua OS está pronta!',
                    customerPhones: const [
                      CustomerPhones(
                        id: 1,
                        number: '11999998888',
                        isMain: true,
                      ),
                    ],
                    blockedReasons: const [
                      'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
                    ],
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      final checkbox = tester.widget<CheckboxListTile>(
        find.descendant(
          of: find.bySemanticsIdentifier(
            'orderDetails.readyNotification.notifyCustomer',
          ),
          matching: find.byType(CheckboxListTile),
        ),
      );
      expect(checkbox.value, isFalse);
      expect(checkbox.onChanged, isNull);
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.notifyBlocked',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.notifyPhone',
        ),
        findsNothing,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.readyNotification.preview'),
        findsNothing,
      );

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.readyNotification.confirm'),
      );
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.notifyCustomer, isFalse);
      expect(result!.notifyPhoneId, isNull);
      expect(result!.customMessage, isNull);
    },
  );
}
