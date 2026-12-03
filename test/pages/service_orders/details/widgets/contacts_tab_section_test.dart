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
}) {
  return CustomerContact(
    id: id,
    deviceId: 1001,
    technicianId: 2,
    technicianName: 'Carlos',
    phone: '11988887777',
    phoneNumber: '11988887777',
    phoneLabel: phoneLabel,
    mainPhone: mainPhone,
    type: 'mensagem',
    hasMadeContact: true,
    lastContact: DateTime(2026, 12, 3, 10, 30),
    conversation: 'Cliente avisado',
    deviceStatus: StatusEnum.ready,
  );
}

Widget _host(List<CustomerContact> contacts) {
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
          isClosed: false,
          onAddContact: (_) {},
          onEditContact: (_, _) {},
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
}
