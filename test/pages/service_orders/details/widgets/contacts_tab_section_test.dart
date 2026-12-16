import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/contacts_tab_section.dart';

import '../../../../support/widget_test_harness.dart';

CustomerContact _contact({
  int id = 1,
  String? phoneLabel,
  bool mainPhone = true,
  bool automated = false,
  String deliveryStatus = 'MANUAL',
  int? technicianId = 2,
  String? technicianName = 'Carlos',
}) {
  return CustomerContact(
    id: id,
    deviceId: 1001,
    technicianId: technicianId,
    technicianName: technicianName,
    phone: '11988887777',
    phoneNumber: '11988887777',
    phoneLabel: phoneLabel,
    mainPhone: mainPhone,
    automated: automated,
    deliveryStatus: deliveryStatus,
    type: 'mensagem',
    hasMadeContact: true,
    lastContact: DateTime(2026, 12, 3, 10, 30),
    conversation: 'Cliente avisado',
    deviceStatus: StatusEnum.ready,
  );
}

Widget _host(
  List<CustomerContact> contacts, {
  ValueChanged<int>? onMarkContactSent,
  bool isClosed = false,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        height: 700,
        width: 900,
        child: ContactsTabSection(
          orderId: 1001,
          currentOrderStatus: StatusEnum.ready,
          customerPhones: const [
            CustomerPhones(id: 1, number: '11988887777', isMain: true),
            CustomerPhones(
              id: 2,
              number: '1133334444',
              isMain: false,
              name: 'Esposa',
            ),
          ],
          contacts: contacts,
          isClosed: isClosed,
          onAddContact: (_) {},
          onEditContact: (_, _) {},
          onMarkContactSent: onMarkContactSent,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('exibe o apelido do telefone usado no card de contato', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _host([_contact(id: 7, phoneLabel: 'Esposa', mainPhone: false)]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Esposa'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('orderDetails.contact.phoneLabel.7'),
      findsOneWidget,
    );
  });

  testWidgets('expõe o resumo do contato na árvore de semântica', (
    tester,
  ) async {
    await pumpAppWidget(tester, _host([_contact(id: 13)]));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('orderDetails.contact.conversation.13'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Cliente avisado'), findsOneWidget);
  });

  testWidgets('cai em "Telefone principal" quando a API não envia o apelido', (
    tester,
  ) async {
    await pumpAppWidget(tester, _host([_contact(id: 8)]));
    await tester.pumpAndSettle();

    expect(find.text('Telefone principal'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('orderDetails.contact.phoneLabel.8'),
      findsOneWidget,
    );
  });

  group('técnico nulo em contatos automáticos (C2 da API)', () {
    testWidgets('contato automático sem técnico exibe "Sistema"', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        _host([
          _contact(
            id: 11,
            automated: true,
            deliveryStatus: 'FAILED',
            technicianId: null,
            technicianName: null,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Contactante: Sistema'), findsOneWidget);
      expect(find.text('Falha no envio'), findsOneWidget);
    });

    testWidgets('contato manual sem técnico omite a linha do contactante', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        _host([_contact(id: 12, technicianId: null, technicianName: null)]),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Contactante:'), findsNothing);
      expect(find.text('Cliente avisado'), findsOneWidget);
    });
  });

  testWidgets(
    'falha no envio mostra "Enviar pelo WhatsApp" dentro do card do contato',
    (tester) async {
      await pumpAppWidget(
        tester,
        _host([
          _contact(id: 5, automated: true, deliveryStatus: 'FAILED'),
        ], onMarkContactSent: (_) {}),
      );
      await tester.pumpAndSettle();

      final card = find.bySemanticsIdentifier('orderDetails.contact.card.5');
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.bySemanticsIdentifier(
            'orderDetails.contact.sendWhatsApp.5',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.bySemanticsIdentifier(
            'orderDetails.contact.markSent.5',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Falha no envio')),
        findsOneWidget,
      );
    },
  );

  group('notificações automáticas (WORKS-16)', () {
    testWidgets('exibe o chip "Automático" quando o envio deu certo', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        _host([_contact(id: 3, automated: true, deliveryStatus: 'SENT')]),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('orderDetails.contact.automatedBadge.3'),
        findsOneWidget,
      );
      expect(find.text('Automático'), findsOneWidget);
      expect(find.text('Falha no envio'), findsNothing);
      expect(
        find.bySemanticsIdentifier('orderDetails.contact.markSent.3'),
        findsNothing,
      );
    });

    testWidgets('contato manual não exibe chips de envio', (tester) async {
      await pumpAppWidget(tester, _host([_contact(id: 4)]));
      await tester.pumpAndSettle();

      expect(find.text('Automático'), findsNothing);
      expect(find.text('Falha no envio'), findsNothing);
    });

    testWidgets(
      'falha no envio mostra o alerta, o wa.me e "Marcar como enviado"',
      (tester) async {
        final marked = <int>[];
        await pumpAppWidget(
          tester,
          _host([
            _contact(id: 5, automated: true, deliveryStatus: 'FAILED'),
          ], onMarkContactSent: marked.add),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('orderDetails.contact.failedBadge.5'),
          findsOneWidget,
        );
        expect(find.text('Falha no envio'), findsOneWidget);
        expect(find.text('Automático'), findsNothing);
        expect(
          find.bySemanticsIdentifier('orderDetails.contact.sendWhatsApp.5'),
          findsOneWidget,
        );

        await tester.tap(
          find.bySemanticsIdentifier('orderDetails.contact.markSent.5'),
        );
        await tester.pumpAndSettle();

        // Confirmação antes de chamar o endpoint mark-sent.
        expect(marked, isEmpty);
        expect(
          find.text('Confirma que a mensagem foi enviada pelo WhatsApp?'),
          findsOneWidget,
        );

        await tester.tap(
          find.bySemanticsIdentifier(
            'orderDetails.contact.markSentDialog.5.confirm',
          ),
        );
        await tester.pumpAndSettle();

        expect(marked, [5]);
      },
    );

    testWidgets('cancelar "Marcar como enviado" não chama o endpoint', (
      tester,
    ) async {
      final marked = <int>[];
      await pumpAppWidget(
        tester,
        _host([
          _contact(id: 9, automated: true, deliveryStatus: 'FAILED'),
        ], onMarkContactSent: marked.add),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.contact.markSent.9'),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.contact.markSentDialog.9.cancel',
        ),
      );
      await tester.pumpAndSettle();

      expect(marked, isEmpty);
      expect(
        find.bySemanticsIdentifier('orderDetails.contact.failedBadge.9'),
        findsOneWidget,
      );
    });

    testWidgets(
      'OS encerrada mantém o wa.me mas oculta "Marcar como enviado"',
      (tester) async {
        await pumpAppWidget(
          tester,
          _host(
            [_contact(id: 6, automated: true, deliveryStatus: 'FAILED')],
            onMarkContactSent: (_) {},
            isClosed: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('orderDetails.contact.sendWhatsApp.6'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.contact.markSent.6'),
          findsNothing,
        );
      },
    );
  });
}
