import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/widgets/service_order/notify_customer_controls.dart';

import '../../support/widget_test_harness.dart';

void main() {
  const phones = [
    CustomerPhones(id: 1, number: '11999990000', isMain: true),
    CustomerPhones(id: 2, number: '11988887777', isMain: false, name: 'Esposa'),
  ];

  Future<void> pumpControls(
    WidgetTester tester, {
    required bool notify,
    required List<String> blockedReasons,
    required ValueChanged<bool> onNotifyChanged,
    List<CustomerPhones> phoneList = phones,
    Size surfaceSize = const Size(900, 700),
    TextScaler? textScaler,
  }) async {
    await pumpAppWidget(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: NotifyCustomerControls(
            semanticsPrefix: 'test',
            title: 'Avisar o cliente por WhatsApp',
            subtitle: 'Mensagem automática de OS pronta para retirada.',
            notify: notify,
            onNotifyChanged: onNotifyChanged,
            phones: phoneList,
            selectedPhoneId: null,
            onPhoneChanged: (_) {},
            blockedReasons: blockedReasons,
          ),
        ),
      ),
      surfaceSize: surfaceSize,
      textScaler: textScaler,
    );
    await tester.pumpAndSettle();
  }

  CheckboxListTile checkbox(WidgetTester tester) => tester.widget(
    find.descendant(
      of: find.bySemanticsIdentifier('test.notifyCustomer'),
      matching: find.byType(CheckboxListTile),
    ),
  );

  group('NotifyCustomerControls', () {
    testWidgets('liberado: checkbox marcado, alternável e com telefone', (
      tester,
    ) async {
      bool? changed;
      await pumpControls(
        tester,
        notify: true,
        blockedReasons: const [],
        onNotifyChanged: (value) => changed = value,
      );

      expect(checkbox(tester).value, isTrue);
      expect(checkbox(tester).onChanged, isNotNull);
      expect(find.bySemanticsIdentifier('test.notifyPhone'), findsOneWidget);
      expect(find.bySemanticsIdentifier('test.notifyBlocked'), findsNothing);

      await tester.tap(find.bySemanticsIdentifier('test.notifyCustomer'));
      await tester.pumpAndSettle();

      expect(changed, isFalse);
    });

    testWidgets('bloqueado: desmarcado, sem seleção e com aviso', (
      tester,
    ) async {
      var changed = 0;
      await pumpControls(
        tester,
        notify: true,
        blockedReasons: const [
          'Envio automático desabilitado. Ative em Configurações → Mensagens.',
        ],
        onNotifyChanged: (_) => changed++,
      );

      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNull);
      expect(find.bySemanticsIdentifier('test.notifyBlocked'), findsOneWidget);
      expect(
        find.text(
          'Envio automático desabilitado. Ative em Configurações → Mensagens.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier('test.notifyPhone'), findsNothing);

      await tester.tap(find.bySemanticsIdentifier('test.notifyCustomer'));
      await tester.pumpAndSettle();

      expect(changed, 0);
    });

    testWidgets('bloqueado por dois motivos mostra os dois avisos', (
      tester,
    ) async {
      await pumpControls(
        tester,
        notify: false,
        blockedReasons: const [
          'Envio automático desabilitado. Ative em Configurações → Mensagens.',
          'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
        ],
        onNotifyChanged: (_) {},
      );

      expect(
        find.text(
          'Envio automático desabilitado. Ative em Configurações → Mensagens.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('bloqueado com textos longos em 390px na escala 1.3x', (
    tester,
  ) async {
    await pumpControls(
      tester,
      notify: false,
      phoneList: const [
        CustomerPhones(
          id: 1,
          number: '11999990000',
          isMain: true,
          name: 'Telefone principal da empresa matriz (financeiro)',
        ),
      ],
      blockedReasons: const [
        'Envio automático desabilitado. Ative em Configurações → Mensagens.',
        'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
      ],
      onNotifyChanged: (_) {},
      surfaceSize: const Size(390, 844),
      textScaler: const TextScaler.linear(1.3),
    );

    expect(find.bySemanticsIdentifier('test.notifyBlocked'), findsOneWidget);
    expect(
      find.text('WhatsApp desconectado. Conecte em Configurações → Mensagens.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
