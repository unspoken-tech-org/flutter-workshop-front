import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/ready_notification_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

void main() {
  testWidgets(
    'modal PRONTO edita chips inline, permite remover/inserir e renderiza variáveis ao confirmar',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1200, 900));
      StatusChangeNotification? result;
      const variables = NotificationTemplateVariables(
        customer: 'Maria Silva',
        order: '1001',
        device: 'Televisor Samsung',
        amount: Money.fromCents(20000),
        balance: Money.fromCents(15000),
        accessories: 'carregador e capa',
        defect: 'Não liga',
        report: 'Troca da placa principal',
        warranty: '12/03/2026',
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

      // Barra de inserção abaixo do campo; chips vivem dentro do texto.
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.placeholder.valor',
        ),
        findsOneWidget,
      );

      final messageInput = find.descendant(
        of: find.bySemanticsIdentifier(
          'orderDetails.readyNotification.messageInput',
        ),
        matching: find.byType(EditableText),
      );
      final controller =
          tester.widget<EditableText>(messageInput).controller
              as NotificationTemplateController;
      expect(controller.templateText, templateBody);
      // Contrato E2E (f26): × de cada chip.
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.messageInput.chip.0.cliente',
        ),
        findsOneWidget,
      );

      // Remove {cliente} com Backspace logo após o chip.
      await tester.showKeyboard(messageInput);
      controller.templateSelection = const TextSelection.collapsed(offset: 13);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.templateText, 'Olá , sua OS #{os} está pronta!');

      // Insere {valor} na posição atual do cursor.
      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.placeholder.valor',
        ),
      );
      await tester.pump();
      expect(controller.templateText, 'Olá {valor}, sua OS #{os} está pronta!');
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.messageInput.chip.0.valor',
        ),
        findsOneWidget,
      );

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

  testWidgets(
    'modal PRONTO mantém o preview visível ao editar e atualiza ao digitar',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1200, 900));
      const variables = NotificationTemplateVariables(
        customer: 'Maria Silva',
        order: '1001',
        device: 'Televisor Samsung',
        amount: Money.fromCents(20000),
        balance: Money.fromCents(15000),
        accessories: 'carregador e capa',
        defect: 'Não liga',
        report: 'Troca da placa principal',
        warranty: '12/03/2026',
      );
      const templateBody = 'Olá {cliente}, sua OS #{os} está pronta!';
      final rendered = variables.applyTo(templateBody);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  await ReadyNotificationDialog.show(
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
                    hasUnsavedChanges: true,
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

      // Modo leitura: preview com a mensagem renderizada.
      expect(
        find.bySemanticsIdentifier('orderDetails.readyNotification.preview'),
        findsOneWidget,
      );
      expect(find.text(rendered), findsOneWidget);

      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.editMessage',
        ),
      );
      await tester.pumpAndSettle();

      // Modo edição: preview continua visível com o mesmo conteúdo inicial.
      expect(
        find.bySemanticsIdentifier('orderDetails.readyNotification.preview'),
        findsOneWidget,
      );
      expect(find.text(rendered), findsOneWidget);
      // Aviso de dados salvos segue visível no modo edição.
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.staleDataHint',
        ),
        findsOneWidget,
      );

      // Digitar atualiza o preview em tempo real, reutilizando applyTo.
      final messageInput = find.descendant(
        of: find.bySemanticsIdentifier(
          'orderDetails.readyNotification.messageInput',
        ),
        matching: find.byType(EditableText),
      );
      (tester.widget<EditableText>(messageInput).controller
              as NotificationTemplateController)
          .setPlainText('Oi {cliente}, retire {aparelho}!');
      await tester.pump();
      expect(
        find.text('Oi Maria Silva, retire Televisor Samsung!'),
        findsOneWidget,
      );
      expect(find.text(rendered), findsNothing);
    },
  );

  testWidgets('modal PRONTO atualiza o preview ao inserir variável pelo chip', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    const variables = NotificationTemplateVariables(
      customer: 'Maria Silva',
      order: '1001',
      device: 'Televisor Samsung',
      amount: Money.fromCents(20000),
      balance: Money.fromCents(15000),
      accessories: 'carregador e capa',
      defect: 'Não liga',
      report: 'Troca da placa principal',
      warranty: '12/03/2026',
    );
    const templateBody = 'Olá {cliente}, sua OS está pronta!';
    final rendered = variables.applyTo(templateBody);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                await ReadyNotificationDialog.show(
                  context,
                  orderId: 1001,
                  renderedMessage: rendered,
                  templateBody: templateBody,
                  variables: variables,
                  customerPhones: const [
                    CustomerPhones(id: 1, number: '11999998888', isMain: true),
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
      find.bySemanticsIdentifier('orderDetails.readyNotification.editMessage'),
    );
    await tester.pumpAndSettle();

    expect(find.text(rendered), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier(
        'orderDetails.readyNotification.placeholder.garantia',
      ),
    );
    await tester.pump();

    final expected = variables.applyTo('$templateBody{garantia}');
    expect(find.text(expected), findsOneWidget);
  });

  testWidgets('modal PRONTO bloqueia mensagem renderizada acima do limite', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    StatusChangeNotification? result;
    final variables = NotificationTemplateVariables(
      customer: 'A' * 4100,
      order: '1001',
      device: 'Televisor Samsung',
      amount: const Money.fromCents(20000),
      balance: const Money.fromCents(15000),
      accessories: 'carregador e capa',
      defect: 'Não liga',
      report: 'Troca da placa principal',
      warranty: '12/03/2026',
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
                    CustomerPhones(id: 1, number: '11999998888', isMain: true),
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
      find.bySemanticsIdentifier('orderDetails.readyNotification.editMessage'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.readyNotification.confirm'),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier(
        'orderDetails.readyNotification.messageTooLong',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('o limite é 4096'), findsOneWidget);
    expect(find.byType(ReadyNotificationDialog), findsOneWidget);
    expect(result, isNull);
  });
}
