import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_header_card.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';

import '../../../../support/fixtures/customer_fixture.dart';
import '../../../../support/widget_test_harness.dart';

Widget _wrap(CustomerModel customer) => MaterialApp(
  theme: WsTheme.light(),
  home: Scaffold(
    body: SingleChildScrollView(
      child: CustomerHeaderCard(
        customer: customer,
        physicalDeviceCount: 0,
        totalOrdersCount: 0,
        onSaveCustomer: (_) async => true,
      ),
    ),
  ),
);

Widget _editableWrap(
  CustomerModel customer,
  ValueChanged<InputCustomer?> onSaved,
) => MaterialApp(
  theme: WsTheme.light(),
  home: Scaffold(
    body: SingleChildScrollView(
      child: CustomerHeaderCard(
        customer: customer,
        physicalDeviceCount: 0,
        totalOrdersCount: 0,
        onSaveCustomer: (input) async {
          onSaved(input);
          return true;
        },
      ),
    ),
  ),
);

void main() {
  group('CustomerHeaderCard', () {
    testWidgets('rotula CPF e oferece copiar o documento', (tester) async {
      await tester.pumpWidget(_wrap(makeCustomerModel()));

      expect(find.text('CPF'), findsOneWidget);
      expect(find.text('CPF/CNPJ'), findsNothing);
      expect(find.bySemanticsLabel('Copiar CPF'), findsOneWidget);
    });

    testWidgets('rotula CNPJ quando o documento é pessoa jurídica', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(makeCustomerModel(cpf: '11222333000181')));

      expect(find.text('CNPJ'), findsOneWidget);
      expect(find.text('11.222.333/0001-81'), findsOneWidget);
      expect(find.bySemanticsLabel('Copiar CNPJ'), findsOneWidget);
    });

    testWidgets('mostra o sexo para pessoa física (CPF)', (tester) async {
      await tester.pumpWidget(_wrap(makeCustomerModel(gender: 'Feminino')));

      expect(find.text('Sexo'), findsOneWidget);
      expect(find.text('Feminino'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('customerDetail.gender'),
        findsOneWidget,
      );
    });

    testWidgets('traduz o sexo legado (MALE/FEMALE) no cabeçalho', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(makeCustomerModel(gender: 'MALE')));

      expect(find.text('Sexo'), findsOneWidget);
      expect(find.text('Masculino'), findsOneWidget);
    });

    testWidgets('mantém a linha Sexo com "—" para pessoa jurídica (CNPJ)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(makeCustomerModel(cpf: '11222333000181', gender: '')),
      );

      expect(find.text('CNPJ'), findsOneWidget);
      expect(find.text('Sexo'), findsOneWidget);
      expect(
        find.descendant(
          of: find.bySemanticsIdentifier('customerDetail.gender'),
          matching: find.text('—'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('copia o documento formatado para a área de transferência', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(_wrap(makeCustomerModel()));
      await tester.tap(find.bySemanticsLabel('Copiar CPF'));
      await tester.pump();

      final copy = calls.firstWhere(
        (call) => call.method == 'Clipboard.setData',
      );
      expect(
        (copy.arguments as Map<Object?, Object?>)['text'],
        '529.982.247-25',
      );
    });

    testWidgets('oferece copiar o telefone principal e os secundários', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          makeCustomerModel(
            phones: [
              PhoneModel(
                idCellphone: 10,
                number: '11999991111',
                main: true,
                name: 'Celular',
              ),
              PhoneModel(
                idCellphone: 11,
                number: '1133334444',
                main: false,
                name: 'Recado',
              ),
            ],
          ),
        ),
      );

      expect(find.text('(11) 99999-1111'), findsOneWidget);
      expect(find.text('(11) 3333-4444'), findsOneWidget);
      expect(find.bySemanticsLabel('Copiar Celular'), findsOneWidget);
      expect(find.bySemanticsLabel('Copiar Recado'), findsOneWidget);
    });

    testWidgets('oferece o atalho wa.me em cada telefone do cliente', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          makeCustomerModel(
            phones: [
              PhoneModel(
                idCellphone: 10,
                number: '11999991111',
                main: true,
                name: 'Celular',
              ),
              PhoneModel(
                idCellphone: 11,
                number: '1133334444',
                main: false,
                name: 'Recado',
              ),
            ],
          ),
        ),
      );

      expect(
        find.bySemanticsIdentifier('customerDetail.whatsapp.10'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('customerDetail.whatsapp.11'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Abrir conversa no WhatsApp · Celular'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Abrir conversa no WhatsApp · Recado'),
        findsOneWidget,
      );
    });

    testWidgets('edição mantém o rótulo CPF/CNPJ', (tester) async {
      await tester.pumpWidget(_wrap(makeCustomerModel()));

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();

      expect(find.text('CPF/CNPJ *'), findsOneWidget);
      expect(find.text('CPF'), findsNothing);
    });

    testWidgets('edição oferece Sexo para CPF e salva o valor escolhido', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1400));
      InputCustomer? saved;
      await tester.pumpWidget(
        _editableWrap(
          makeCustomerModel(
            gender: 'F',
            phones: [
              PhoneModel(idCellphone: 1, number: '11999990000', main: true),
            ],
          ),
          (input) => saved = input,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();

      final genderField = find.bySemanticsIdentifier('customerDetail.gender');
      expect(genderField, findsOneWidget);
      expect(find.text('Feminino'), findsOneWidget);

      await tester.tap(genderField);
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.gender.Masculino'),
      );
      await tester.pumpAndSettle();

      final saveButton = find.widgetWithText(FilledButton, 'Salvar alterações');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(saved?.gender, 'Masculino');
    });

    testWidgets('cancelar a edição restaura o sexo original', (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1400));
      await tester.pumpWidget(
        _editableWrap(makeCustomerModel(gender: 'F'), (_) {}),
      );

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier('customerDetail.gender'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.gender.Masculino'),
      );
      await tester.pumpAndSettle();

      final cancelButton = find.bySemanticsIdentifier(
        'customerDetail.cancelEditCustomer',
      );
      await tester.ensureVisible(cancelButton);
      await tester.pumpAndSettle();
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();

      expect(find.text('Feminino'), findsOneWidget);
      expect(find.text('Masculino'), findsNothing);
    });

    testWidgets('edição de CNPJ mantém o Sexo visível e bloqueado, sem enviar '
        'gender', (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1400));
      InputCustomer? saved;
      await tester.pumpWidget(
        _editableWrap(
          makeCustomerModel(
            cpf: '11222333000181',
            gender: '',
            phones: [
              PhoneModel(idCellphone: 1, number: '11999990000', main: true),
            ],
          ),
          (input) => saved = input,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();

      final genderField = find.bySemanticsIdentifier('customerDetail.gender');
      expect(genderField, findsOneWidget);
      expect(find.text('Sexo'), findsOneWidget);
      expect(find.text('Sexo *'), findsNothing);
      expect(find.text('Não se aplica a CNPJ'), findsOneWidget);
      final dropdown = tester.widget<CustomDropdownButtonFormField>(
        find.byType(CustomDropdownButtonFormField),
      );
      expect(dropdown.enabled, isFalse);
      expect(dropdown.validator, isNull);
      final tooltip = tester.widget<Tooltip>(
        find.ancestor(of: genderField, matching: find.byType(Tooltip)),
      );
      expect(tooltip.message, contains('não possui sexo'));
      // Mesma caixa do CPF/CNPJ ao lado: altura igual evita o desalinhamento e
      // a largura de 220 mantém o hint "Não se aplica a CNPJ" em uma linha.
      expect(
        tester.getSize(genderField),
        tester.getSize(find.bySemanticsIdentifier('customerDetail.editCpf')),
      );

      final saveButton = find.widgetWithText(FilledButton, 'Salvar alterações');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(saved?.cpf, '11222333000181');
      expect(saved?.gender, isNull);
    });

    testWidgets(
      'trocar o documento para CNPJ bloqueia o Sexo e limpa o valor',
      (tester) async {
        configureDesktopTestViewport(tester, size: const Size(1440, 1400));
        InputCustomer? saved;
        await tester.pumpWidget(
          _editableWrap(
            makeCustomerModel(
              gender: 'F',
              phones: [
                PhoneModel(idCellphone: 1, number: '11999990000', main: true),
              ],
            ),
            (input) => saved = input,
          ),
        );

        await tester.tap(find.bySemanticsLabel('Editar cliente'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsIdentifier('customerDetail.gender'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsIdentifier('customerDetail.gender.Masculino'),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.bySemanticsIdentifier('customerDetail.editCpf'),
          '11222333000181',
        );
        await tester.pumpAndSettle();

        final genderField = find.bySemanticsIdentifier('customerDetail.gender');
        expect(genderField, findsOneWidget);
        expect(find.text('Não se aplica a CNPJ'), findsOneWidget);
        expect(
          tester
              .widget<CustomDropdownButtonFormField>(
                find.byType(CustomDropdownButtonFormField),
              )
              .enabled,
          isFalse,
        );

        final saveButton = find.widgetWithText(
          FilledButton,
          'Salvar alterações',
        );
        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(saved?.cpf, '11222333000181');
        expect(saved?.gender, isNull);
      },
    );

    testWidgets('mostra a observação do cliente abaixo de identificação e '
        'contatos (D-14)', (tester) async {
      await tester.pumpWidget(
        _wrap(makeCustomerModel(notes: 'Prefere contato por WhatsApp')),
      );

      expect(
        find.bySemanticsIdentifier('customerDetail.notes'),
        findsOneWidget,
      );
      expect(find.text('OBSERVAÇÃO'), findsOneWidget);
      expect(find.text('Prefere contato por WhatsApp'), findsOneWidget);
    });

    testWidgets('omite a observação quando ela é nula ou vazia', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(makeCustomerModel()));

      expect(find.bySemanticsIdentifier('customerDetail.notes'), findsNothing);
      expect(find.text('OBSERVAÇÃO'), findsNothing);

      await tester.pumpWidget(_wrap(makeCustomerModel(notes: '   ')));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('customerDetail.notes'), findsNothing);
    });

    testWidgets('edição carrega e salva a observação do cliente', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1400));

      InputCustomer? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: WsTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CustomerHeaderCard(
                customer: makeCustomerModel(
                  notes: 'Nota antiga',
                  phones: [
                    PhoneModel(
                      idCellphone: 1,
                      number: '11999990000',
                      main: true,
                    ),
                  ],
                ),
                physicalDeviceCount: 0,
                totalOrdersCount: 0,
                onSaveCustomer: (input) async {
                  saved = input;
                  return true;
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();

      final notesField = find.bySemanticsIdentifier('customerDetail.editNotes');
      expect(notesField, findsOneWidget);
      expect(find.text('Nota antiga'), findsOneWidget);

      await tester.enterText(notesField, '  Nota nova  ');
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: notesField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        '  Nota nova  ',
      );

      final saveButton = find.widgetWithText(FilledButton, 'Salvar alterações');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(saved?.notes, 'Nota nova');
    });
  });

  group('CustomerHeaderCard telefones secundários e cópia', () {
    testWidgets('copia o telefone formatado para a área de transferência', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        _wrap(
          makeCustomerModel(
            phones: [
              PhoneModel(
                idCellphone: 10,
                number: '11999991111',
                main: true,
                name: 'Celular',
              ),
            ],
          ),
        ),
      );
      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.copyPhone.10'),
      );
      await tester.pump();

      final copy = calls.firstWhere(
        (call) => call.method == 'Clipboard.setData',
      );
      expect(
        (copy.arguments as Map<Object?, Object?>)['text'],
        '(11) 99999-1111',
      );
    });

    testWidgets('adiciona telefone secundário e envia no salvamento', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1400));
      InputCustomer? saved;
      await tester.pumpWidget(
        _editableWrap(
          makeCustomerModel(
            gender: 'F',
            phones: [
              PhoneModel(idCellphone: 1, number: '11999990000', main: true),
            ],
          ),
          (input) => saved = input,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.addSecondaryPhone'),
      );
      await tester.pumpAndSettle();

      final nameField = find.bySemanticsIdentifier(
        'customerDetail.editSecondaryPhoneName.0',
      );
      final numberField = find.bySemanticsIdentifier(
        'customerDetail.editSecondaryPhoneNumber.0',
      );
      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Trabalho');
      await tester.ensureVisible(numberField);
      await tester.enterText(numberField, '1133334444');
      await tester.pump();

      final saveButton = find.widgetWithText(FilledButton, 'Salvar alterações');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(saved?.phones, hasLength(2));
      expect(saved?.phones.first.isPrimary, isTrue);
      expect(saved?.phones.last.name, 'Trabalho');
      expect(saved?.phones.last.number, '1133334444');
      expect(saved?.phones.last.isPrimary, isFalse);
    });

    testWidgets('remove telefone secundário e envia só o principal', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1400));
      InputCustomer? saved;
      await tester.pumpWidget(
        _editableWrap(
          makeCustomerModel(
            gender: 'F',
            phones: [
              PhoneModel(idCellphone: 1, number: '11999990000', main: true),
              PhoneModel(
                idCellphone: 2,
                number: '1133334444',
                main: false,
                name: 'Trabalho',
              ),
            ],
          ),
          (input) => saved = input,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.removeSecondaryPhone.0'),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsIdentifier('customerDetail.editSecondaryPhoneNumber.0'),
        findsNothing,
      );

      final saveButton = find.widgetWithText(FilledButton, 'Salvar alterações');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(saved?.phones, hasLength(1));
      expect(saved?.phones.single.id, 1);
      expect(saved?.phones.single.isPrimary, isTrue);
    });

    testWidgets('cancelar a edição restaura os telefones originais', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1400));
      await tester.pumpWidget(
        _editableWrap(
          makeCustomerModel(
            gender: 'F',
            phones: [
              PhoneModel(idCellphone: 1, number: '11999990000', main: true),
              PhoneModel(
                idCellphone: 2,
                number: '1133334444',
                main: false,
                name: 'Trabalho',
              ),
            ],
          ),
          (_) {},
        ),
      );

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.removeSecondaryPhone.0'),
      );
      await tester.pumpAndSettle();

      final cancelButton = find.bySemanticsIdentifier(
        'customerDetail.cancelEditCustomer',
      );
      await tester.ensureVisible(cancelButton);
      await tester.pumpAndSettle();
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();

      expect(find.text('(11) 3333-4444'), findsOneWidget);
      expect(find.text('Trabalho'), findsOneWidget);
    });
  });

  group('CustomerHeaderCard em telas estreitas', () {
    final phones = [
      PhoneModel(
        idCellphone: 1,
        number: '11999991234',
        main: true,
        name: 'Celular de contato principal',
      ),
      PhoneModel(
        idCellphone: 2,
        number: '21988887777',
        main: false,
        name: 'Recado do filho mais velho',
      ),
    ];

    /// Monta o cabeçalho com a margem da página de detalhe (20 px) e a escala
    /// de fonte do usuário, no viewport [width] x 900.
    Future<void> pumpHeader(
      WidgetTester tester, {
      required double width,
      double textScale = 1.0,
      CustomerModel? customer,
      int physicalDeviceCount = 0,
      int totalOrdersCount = 0,
    }) async {
      configureDesktopTestViewport(tester, size: Size(width, 900));
      await tester.pumpWidget(
        MaterialApp(
          theme: WsTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: CustomerHeaderCard(
                customer: customer ?? makeCustomerModel(phones: phones),
                physicalDeviceCount: physicalDeviceCount,
                totalOrdersCount: totalOrdersCount,
                onSaveCustomer: (_) async => true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    for (final width in [390.0, 1280.0]) {
      for (final (count, deviceLabel, orderLabel) in [
        (0, 'aparelhos físicos', 'ordens de serviço'),
        (1, 'aparelho físico', 'ordem de serviço'),
        (2, 'aparelhos físicos', 'ordens de serviço'),
      ]) {
        testWidgets('métricas com contagem $count concordam em número em '
            '${width.toInt()} px', (tester) async {
          await pumpHeader(
            tester,
            width: width,
            physicalDeviceCount: count,
            totalOrdersCount: count,
          );

          expect(find.text('$count $deviceLabel'), findsOneWidget);
          expect(find.text('$count $orderLabel'), findsOneWidget);
        });
      }
    }

    for (final width in [360.0, 411.0]) {
      for (final textScale in [1.0, 1.25]) {
        testWidgets(
          'telefones de nome longo: número inteiro e atalhos dentro da tela '
          'em ${width.toInt()} px, escala $textScale',
          (tester) async {
            await pumpHeader(tester, width: width, textScale: textScale);

            expect(tester.takeException(), isNull);
            for (final phone in phones) {
              final numberRect = tester.getRect(
                find.text(BrFormat.phone(phone.number)),
              );
              expect(numberRect.left, greaterThanOrEqualTo(0));
              expect(numberRect.right, lessThanOrEqualTo(width));

              final copyRect = tester.getRect(
                find.bySemanticsIdentifier(
                  'customerDetail.copyPhone.${phone.idCellphone}',
                ),
              );
              expect(copyRect.right, lessThanOrEqualTo(width));

              final whatsappRect = tester.getRect(
                find.bySemanticsIdentifier(
                  'customerDetail.whatsapp.${phone.idCellphone}',
                ),
              );
              expect(whatsappRect.right, lessThanOrEqualTo(width));
              expect(whatsappRect.width, greaterThanOrEqualTo(44));
            }
          },
        );
      }
    }

    testWidgets('no desktop contatos ficam em linha com ações à direita', (
      tester,
    ) async {
      await pumpHeader(tester, width: 1280);

      final label = find.text('Celular de contato principal');
      final number = find.text(BrFormat.phone('11999991234'));
      final copy = find.bySemanticsIdentifier('customerDetail.copyPhone.1');
      final whatsapp = find.bySemanticsIdentifier('customerDetail.whatsapp.1');
      expect(label, findsOneWidget);
      expect(number, findsOneWidget);

      final labelRect = tester.getRect(label);
      final numberRect = tester.getRect(number);
      final copyRect = tester.getRect(copy);
      final whatsappRect = tester.getRect(whatsapp);
      expect(numberRect.left, greaterThanOrEqualTo(labelRect.left));
      expect(copyRect.right, lessThanOrEqualTo(1280));
      expect(whatsappRect.right, lessThanOrEqualTo(1280));
      expect(copyRect.width, 24);
      expect(copyRect.height, 24);
      expect(whatsappRect.width, 24);
      expect(whatsappRect.height, 24);
      expect(whatsappRect.center.dy, closeTo(copyRect.center.dy, 0.5));
      expect(tester.takeException(), isNull);
    });

    for (final width in [390.0, 1280.0]) {
      for (final textScale in [1.0, 1.25]) {
        testWidgets(
          'nome, e-mail, telefone e observação longos não estouram em '
          '${width.toInt()} px, escala $textScale',
          (tester) async {
            const longName =
                'Maria Fernanda Silva de Albuquerque Nascimento Pereira';
            const longEmail =
                'maria.fernanda.albuquerque.nascimento.pereira@'
                'oficina-eletronica-exemplo.com.br';
            final longPhones = [
              PhoneModel(
                idCellphone: 1,
                number: '11999991234',
                main: true,
                name: 'Celular de contato principal do responsável',
              ),
              PhoneModel(
                idCellphone: 2,
                number: '21988887777',
                main: false,
                name: 'Recado do filho mais velho no trabalho',
              ),
            ];
            await pumpHeader(
              tester,
              width: width,
              textScale: textScale,
              customer: makeCustomerModel(
                name: longName,
                email: longEmail,
                gender: 'F',
                notes:
                    'Prefere contato via WhatsApp no período da tarde; '
                    'só retira após as 15h com autorização por escrito.',
                phones: longPhones,
              ),
            );

            expect(tester.takeException(), isNull);
            for (final text in [
              longName,
              longEmail,
              longPhones.first.name!,
              longPhones.last.name!,
            ]) {
              final rect = tester.getRect(find.text(text));
              expect(rect.left, greaterThanOrEqualTo(0));
              expect(rect.right, lessThanOrEqualTo(width));
            }
            for (final phone in longPhones) {
              final numberRect = tester.getRect(
                find.text(BrFormat.phone(phone.number)),
              );
              expect(numberRect.left, greaterThanOrEqualTo(0));
              expect(numberRect.right, lessThanOrEqualTo(width));
              final copyRect = tester.getRect(
                find.bySemanticsIdentifier(
                  'customerDetail.copyPhone.${phone.idCellphone}',
                ),
              );
              final whatsappRect = tester.getRect(
                find.bySemanticsIdentifier(
                  'customerDetail.whatsapp.${phone.idCellphone}',
                ),
              );
              expect(copyRect.right, lessThanOrEqualTo(width));
              expect(whatsappRect.right, lessThanOrEqualTo(width));
              if (width == 390) {
                expect(whatsappRect.width, greaterThanOrEqualTo(44));
              }
            }
          },
        );
      }
    }
  });
}
