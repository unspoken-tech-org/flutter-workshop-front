import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';

Map<String, dynamic> _contactJson({Map<String, dynamic> overrides = const {}}) {
  return {
    'id': 7,
    'deviceId': 1001,
    'technicianId': 2,
    'technicianName': 'Carlos',
    'phone': '1133334444',
    'phoneNumber': '1133334444',
    'type': 'mensagem',
    'hasMadeContact': true,
    'lastContact': '2026-12-03T10:30:00',
    'conversation': 'Cliente avisado',
    'deviceStatus': 'EM_ANDAMENTO',
    ...overrides,
  };
}

void main() {
  group('CustomerContact — telefone do contato', () {
    test('lê phoneLabel, mainPhone, automated e deliveryStatus da API', () {
      final contact = CustomerContact.fromJson(
        _contactJson(
          overrides: const {
            'phoneLabel': 'Esposa',
            'mainPhone': false,
            'automated': true,
            'deliveryStatus': 'SENT',
          },
        ),
      );

      expect(contact.phoneLabel, 'Esposa');
      expect(contact.effectivePhoneLabel, 'Esposa');
      expect(contact.mainPhone, isFalse);
      expect(contact.automated, isTrue);
      expect(contact.deliveryStatus, 'SENT');
    });

    test('mantém compatibilidade quando a API não envia os campos novos', () {
      final contact = CustomerContact.fromJson(_contactJson());

      expect(contact.phoneLabel, isNull);
      expect(contact.mainPhone, isTrue);
      expect(contact.automated, isFalse);
      expect(contact.deliveryStatus, 'MANUAL');
      expect(contact.effectivePhoneLabel, 'Telefone principal');
    });
  });

  group('CustomerContact — técnico do contato', () {
    test('aceita technicianId e technicianName nulos no JSON', () {
      final contact = CustomerContact.fromJson(
        _contactJson(
          overrides: const {
            'technicianId': null,
            'technicianName': null,
            'automated': true,
            'deliveryStatus': 'SENT',
          },
        ),
      );

      expect(contact.technicianId, isNull);
      expect(contact.technicianName, isNull);
      expect(contact.effectiveTechnicianName, 'Sistema');
    });

    test('contato manual sem técnico não inventa um contactante', () {
      final contact = CustomerContact.fromJson(
        _contactJson(
          overrides: const {
            'technicianId': null,
            'technicianName': null,
            'automated': false,
          },
        ),
      );

      expect(contact.effectiveTechnicianName, isNull);
    });

    test('mantém o nome do técnico quando a API envia', () {
      final contact = CustomerContact.fromJson(_contactJson());

      expect(contact.technicianId, 2);
      expect(contact.effectiveTechnicianName, 'Carlos');
    });
  });

  group('ServiceOrderContact — telefone do contato', () {
    test('lê o apelido e o vínculo com o telefone principal', () {
      final contact = ServiceOrderContact.fromJson(
        _contactJson(
          overrides: const {
            'phoneLabel': 'Trabalho',
            'mainPhone': false,
            'automated': false,
            'deliveryStatus': 'MANUAL',
          },
        ),
      );

      expect(contact.phoneLabel, 'Trabalho');
      expect(contact.mainPhone, isFalse);
      expect(contact.automated, isFalse);
      expect(contact.deliveryStatus, 'MANUAL');
    });

    test('cai no padrão "Telefone principal" quando os campos faltam', () {
      final contact = ServiceOrderContact.fromJson(_contactJson());

      expect(contact.phoneLabel, isNull);
      expect(contact.mainPhone, isTrue);
      expect(contact.deliveryStatus, 'MANUAL');
    });
  });

  group('CustomerPhones — apelido', () {
    test('usa o nome cadastrado e o lê do JSON', () {
      final phone = CustomerPhones.fromJson(const {
        'id': 2,
        'number': '1133334444',
        'main': false,
        'name': 'Esposa',
      });

      expect(phone.alias, 'Esposa');
      expect(phone.isMain, isFalse);
      expect(phone.formattedNumber, '(11) 3333-4444');
    });

    test('cai no rótulo do papel quando não há apelido', () {
      const main = CustomerPhones(id: 1, number: '11999998888', isMain: true);
      const secondary = CustomerPhones(
        id: 2,
        number: '1133334444',
        isMain: false,
      );

      expect(main.alias, 'Telefone principal');
      expect(secondary.alias, 'Telefone secundário');
    });
  });
}
