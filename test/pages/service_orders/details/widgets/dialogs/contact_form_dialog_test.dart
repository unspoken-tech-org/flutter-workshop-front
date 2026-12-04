import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/contact_form_dialog.dart';
import 'package:provider/provider.dart';

import '../../../../../support/widget_test_harness.dart';

const _dialogId = 'orderDetails.contactDialog';

String _triggerId(String field) => '$_dialogId.$field';

String _optionId(String field, String key) => '${_triggerId(field)}.$key';

class _DialogHost extends StatefulWidget {
  final int orderId;
  final StatusEnum currentOrderStatus;
  final List<CustomerPhones> customerPhones;
  final CustomerContact? existing;
  final ContactType? initialContactType;
  final CustomerPhones? initialPhone;
  final DateTime? initialDate;
  final String? initialTechnicianName;

  const _DialogHost({
    super.key,
    required this.orderId,
    required this.currentOrderStatus,
    required this.customerPhones,
    this.existing,
    this.initialContactType,
    this.initialPhone,
    this.initialDate,
    this.initialTechnicianName,
  });

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  ContactFormResult? result;

  Future<void> _open() async {
    final selected = await ContactFormDialog.show(
      context,
      orderId: widget.orderId,
      currentOrderStatus: widget.currentOrderStatus,
      customerPhones: widget.customerPhones,
      existing: widget.existing,
      initialContactType: widget.initialContactType,
      initialPhone: widget.initialPhone,
      initialDate: widget.initialDate,
      initialTechnicianName: widget.initialTechnicianName,
    );
    if (selected != null && mounted) {
      setState(() => result = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: _open,
          child: const Text('Abrir contato'),
        ),
      ),
    );
  }
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  StatusEnum currentOrderStatus = StatusEnum.inProgress,
  List<CustomerPhones> customerPhones = const [],
  CustomerContact? existing,
  ContactType? initialContactType,
  CustomerPhones? initialPhone,
  DateTime? initialDate,
  String? initialTechnicianName,
}) async {
  final hostKey = GlobalKey<_DialogHostState>();
  await pumpAppWidget(
    tester,
    Provider<OrderDetailsCatalog>.value(
      value: const OrderDetailsCatalog(technicians: ['Carlos', 'Ana']),
      child: _DialogHost(
        key: hostKey,
        orderId: 1001,
        currentOrderStatus: currentOrderStatus,
        customerPhones: customerPhones,
        existing: existing,
        initialContactType: initialContactType,
        initialPhone: initialPhone,
        initialDate: initialDate,
        initialTechnicianName: initialTechnicianName,
      ),
    ),
  );
  await tester.tap(find.text('Abrir contato'));
  await tester.pumpAndSettle();
  return hostKey;
}

Future<void> _openDropdown(WidgetTester tester, String field) async {
  final trigger = find.bySemanticsIdentifier(_triggerId(field));
  await tester.ensureVisible(trigger);
  await tester.pumpAndSettle();
  await tester.tap(trigger);
  await tester.pumpAndSettle();
}

/// O nó de semântica da opção envolve o conteúdo (texto/ícone), que não é
/// hit-testable: o toque é recebido pelo InkWell do item, logo acima. Por isso
/// o aviso "would not hit test" é esperado e fica silenciado.
Future<void> _selectOption(
  WidgetTester tester,
  String field,
  String key,
) async {
  await _openDropdown(tester, field);
  await tester.tap(
    find.bySemanticsIdentifier(_optionId(field, key)),
    warnIfMissed: false,
  );
  await tester.pumpAndSettle();
}

Future<void> _fillConversation(
  WidgetTester tester, [
  String text = 'Cliente confirmou o orçamento',
]) async {
  await tester.enterText(
    find.bySemanticsIdentifier(_triggerId('conversation')),
    text,
  );
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) async {
  final submit = find.bySemanticsIdentifier(_triggerId('save'));
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  group('render', () {
    testWidgets('mostra todos os campos com os ids de semântica', (
      tester,
    ) async {
      await _openDialog(tester);

      for (final field in [
        'type',
        'technician',
        'phone',
        'deviceStatus',
        'contactStatus',
        'date',
        'conversation',
      ]) {
        expect(
          find.bySemanticsIdentifier(_triggerId(field)),
          findsOneWidget,
          reason: 'campo $field ausente',
        );
      }
    });

    testWidgets('status do aparelho expõe o id estável e não restringe a '
        'lista de encerramento', (tester) async {
      await _openDialog(tester);

      final dropdown = tester.widget<DropdownButton<StatusEnum>>(
        find.byType(DropdownButton<StatusEnum>),
      );
      expect(dropdown.items, hasLength(StatusEnum.selectableValues.length));

      await _openDropdown(tester, 'deviceStatus');

      final entregue = find.bySemanticsIdentifier(
        _optionId('deviceStatus', 'ENTREGUE'),
      );
      expect(entregue, findsOneWidget);
      expect(
        find.descendant(of: entregue, matching: find.text('Entregue')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: entregue,
          matching: find.text('Retirado pelo cliente; começa a garantia'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: entregue,
          matching: find.byIcon(Icons.handshake_outlined),
        ),
        findsOneWidget,
      );
    });

    testWidgets('tipo de contato expõe o ícone de cada canal', (tester) async {
      await _openDialog(tester);

      await _openDropdown(tester, 'type');

      final pessoalmente = find.bySemanticsIdentifier(
        _optionId('type', 'pessoalmente'),
      );
      expect(
        find.descendant(
          of: pessoalmente,
          matching: find.byIcon(Icons.person_outline),
        ),
        findsOneWidget,
      );

      final ligacao = find.bySemanticsIdentifier(_optionId('type', 'ligacao'));
      expect(
        find.descendant(
          of: ligacao,
          matching: find.byIcon(Icons.phone_outlined),
        ),
        findsOneWidget,
      );

      final mensagem = find.bySemanticsIdentifier(
        _optionId('type', 'mensagem'),
      );
      expect(
        find.descendant(
          of: mensagem,
          matching: find.byIcon(Icons.chat_bubble_outline),
        ),
        findsOneWidget,
      );
    });

    testWidgets('status do contato expõe o id estável e o ícone de cada '
        'estado', (tester) async {
      await _openDialog(tester);

      await _openDropdown(tester, 'contactStatus');

      final realizado = find.bySemanticsIdentifier(
        _optionId('contactStatus', 'realizado'),
      );
      expect(realizado, findsOneWidget);
      expect(
        find.descendant(
          of: realizado,
          matching: find.byIcon(Icons.check_circle_outline),
        ),
        findsOneWidget,
      );

      final pendente = find.bySemanticsIdentifier(
        _optionId('contactStatus', 'pendente'),
      );
      expect(pendente, findsOneWidget);
      expect(
        find.descendant(of: pendente, matching: find.byIcon(Icons.schedule)),
        findsOneWidget,
      );
    });
  });

  group('validação', () {
    testWidgets('exige telefone e conversa quando não há dados e mantém o '
        'diálogo aberto', (tester) async {
      await _openDialog(tester);

      await _submit(tester);

      expect(find.text('Selecione um número de telefone'), findsOneWidget);
      expect(find.text('Informe o resumo da conversa'), findsOneWidget);
      expect(find.byType(ContactFormDialog), findsOneWidget);
    });

    testWidgets('selecionar atendimento pessoal dispensa o telefone', (
      tester,
    ) async {
      final hostKey = await _openDialog(tester);

      await _selectOption(tester, 'type', 'pessoalmente');
      await _fillConversation(tester);

      await _submit(tester);

      final result = hostKey.currentState!.result;
      expect(result, isNotNull);
      expect(result!.phone, isNull);
    });
  });

  group('envio', () {
    testWidgets('devolve os padrões do formulário', (tester) async {
      const rawPhone = '11999998888';
      final hostKey = await _openDialog(
        tester,
        currentOrderStatus: StatusEnum.ready,
        customerPhones: const [
          CustomerPhones(id: 1, number: rawPhone, isMain: true),
        ],
      );

      await _fillConversation(tester, '  Cliente avisado por mensagem  ');
      await _submit(tester);

      expect(find.byType(ContactFormDialog), findsNothing);
      final result = hostKey.currentState!.result;
      expect(result, isNotNull);
      expect(ContactType.tryParse(result!.type), ContactType.mensagem);
      expect(result.technicianName, 'Carlos');
      expect(result.phone, BrFormat.phone(rawPhone));
      expect(result.deviceStatus, StatusEnum.ready);
      expect(result.hasMadeContact, isTrue);
      expect(result.conversation, 'Cliente avisado por mensagem');
    });

    testWidgets('devolve status, tipo e status do contato escolhidos', (
      tester,
    ) async {
      final hostKey = await _openDialog(
        tester,
        currentOrderStatus: StatusEnum.inProgress,
        customerPhones: const [
          CustomerPhones(id: 1, number: '11999998888', isMain: true),
        ],
      );

      await _selectOption(tester, 'deviceStatus', 'ENTREGUE');
      await _selectOption(tester, 'contactStatus', 'pendente');
      await _selectOption(tester, 'type', 'pessoalmente');
      await _fillConversation(tester, 'Cliente retirou o aparelho na loja');
      await _submit(tester);

      final result = hostKey.currentState!.result;
      expect(result, isNotNull);
      expect(result!.deviceStatus, StatusEnum.delivered);
      expect(result.hasMadeContact, isFalse);
      expect(ContactType.tryParse(result.type), ContactType.pessoalmente);
      expect(result.phone, isNull);
      expect(result.conversation, 'Cliente retirou o aparelho na loja');
    });

    testWidgets('edição parte dos dados do contato existente', (tester) async {
      final contactDate = DateTime(2026, 1, 2, 15, 30);
      final hostKey = await _openDialog(
        tester,
        currentOrderStatus: StatusEnum.inProgress,
        existing: CustomerContact(
          id: 7,
          deviceId: 1001,
          technicianId: 2,
          technicianName: 'Ana',
          phone: null,
          phoneNumber: '11988887777',
          type: 'ligacao',
          hasMadeContact: false,
          lastContact: contactDate,
          conversation: 'Cliente respondeu',
          deviceStatus: StatusEnum.approved,
        ),
      );

      await _submit(tester);

      final result = hostKey.currentState!.result;
      expect(result, isNotNull);
      expect(ContactType.tryParse(result!.type), ContactType.ligacao);
      expect(result.technicianName, 'Ana');
      expect(result.phone, BrFormat.phone('11988887777'));
      expect(result.deviceStatus, StatusEnum.approved);
      expect(result.hasMadeContact, isFalse);
      // O campo de data carrega só o dia (`dd/MM/yyyy`); a hora original do
      // contato é preservada ao salvar.
      expect(result.lastContact, contactDate);
      expect(result.conversation, 'Cliente respondeu');
    });
  });

  group('técnico pré-selecionado pelo registro assistido', () {
    const mainPhone = CustomerPhones(
      id: 1,
      number: '11999998888',
      isMain: true,
    );

    testWidgets('usa o técnico da OS quando ele está na lista', (tester) async {
      final hostKey = await _openDialog(
        tester,
        customerPhones: const [mainPhone],
        initialTechnicianName: 'Ana',
      );

      expect(find.text('Ana'), findsOneWidget);

      await _fillConversation(tester);
      await _submit(tester);

      expect(hostKey.currentState!.result?.technicianName, 'Ana');
    });

    testWidgets('cai no primeiro técnico quando a OS não tem técnico', (
      tester,
    ) async {
      final hostKey = await _openDialog(
        tester,
        customerPhones: const [mainPhone],
      );

      await _fillConversation(tester);
      await _submit(tester);

      expect(hostKey.currentState!.result?.technicianName, 'Carlos');
    });

    testWidgets('ignora o técnico da OS quando ele não está na lista', (
      tester,
    ) async {
      final hostKey = await _openDialog(
        tester,
        customerPhones: const [mainPhone],
        initialTechnicianName: 'Técnico removido',
      );

      await _fillConversation(tester);
      await _submit(tester);

      expect(hostKey.currentState!.result?.technicianName, 'Carlos');
    });
  });

  group('telefone utilizado pelo apelido', () {
    const mainPhone = CustomerPhones(
      id: 1,
      number: '11999998888',
      isMain: true,
    );
    const spousePhone = CustomerPhones(
      id: 2,
      number: '1133334444',
      isMain: false,
      name: 'Esposa',
    );

    testWidgets('lista os telefones cadastrados e pré-seleciona o principal', (
      tester,
    ) async {
      await _openDialog(tester, customerPhones: const [mainPhone, spousePhone]);

      expect(find.text('Telefone utilizado'), findsOneWidget);
      expect(find.text('Telefone principal'), findsOneWidget);

      await _openDropdown(tester, 'phone');

      expect(find.text('Telefone principal'), findsWidgets);
      expect(find.text('Esposa'), findsOneWidget);
    });

    testWidgets('envia o phoneId do telefone secundário escolhido', (
      tester,
    ) async {
      final hostKey = await _openDialog(
        tester,
        customerPhones: const [mainPhone, spousePhone],
      );

      await _selectOption(tester, 'phone', '(11) 3333-4444');
      await _fillConversation(tester, 'Recado com a esposa');
      await _submit(tester);

      final result = hostKey.currentState!.result;
      expect(result, isNotNull);
      expect(result!.phone, '(11) 3333-4444');
      expect(result.phoneId, 2);
    });
  });

  group('registro assistido pelo atalho de WhatsApp', () {
    const secondaryPhone = CustomerPhones(
      id: 9,
      number: '11977776666',
      isMain: false,
      name: 'Trabalho',
    );

    testWidgets('pré-preenche canal Mensagem, telefone clicado e data/hora', (
      tester,
    ) async {
      final clickedAt = DateTime(2026, 12, 3, 14, 25);
      final hostKey = await _openDialog(
        tester,
        customerPhones: const [
          CustomerPhones(id: 1, number: '11999998888', isMain: true),
          secondaryPhone,
        ],
        initialContactType: ContactType.mensagem,
        initialPhone: secondaryPhone,
        initialDate: clickedAt,
      );

      expect(find.text('Mensagem'), findsOneWidget);
      expect(find.text('Trabalho'), findsOneWidget);
      expect(find.text('03/12/2026'), findsOneWidget);

      await _fillConversation(tester, 'Conversa iniciada pelo wa.me');
      await _submit(tester);

      final result = hostKey.currentState!.result;
      expect(result, isNotNull);
      expect(ContactType.tryParse(result!.type), ContactType.mensagem);
      expect(result.phone, '(11) 97777-6666');
      expect(result.phoneId, 9);
      expect(result.lastContact, clickedAt);
    });
  });
}
