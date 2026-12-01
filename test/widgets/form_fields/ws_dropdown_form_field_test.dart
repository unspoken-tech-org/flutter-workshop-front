import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';

import '../../support/widget_test_harness.dart';

const _items = [
  WsDropdownOption<String>(
    value: 'a',
    label: 'Opção A',
    icon: Icons.check_circle_outline,
    description: 'Primeira opção',
  ),
  WsDropdownOption<String>(
    value: 'b',
    label: 'Opção B',
    icon: Icons.star_outline,
  ),
  WsDropdownOption<String>(
    value: 'c',
    label: 'Opção C',
    description: 'Indisponível',
    enabled: false,
  ),
  WsDropdownOption<String>(
    value: 'd',
    label: 'Opção D',
    semanticsKey: 'stable-key',
  ),
];

class _DropdownHarness extends StatefulWidget {
  final GlobalKey<FormState>? formKey;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final String? initialValue;
  final bool enabled;

  const _DropdownHarness({
    super.key,
    this.formKey,
    this.validator,
    this.onChanged,
    this.initialValue,
    this.enabled = true,
  });

  @override
  State<_DropdownHarness> createState() => _DropdownHarnessState();
}

class _DropdownHarnessState extends State<_DropdownHarness> {
  late String? value = widget.initialValue;

  void setValueExternally(String? newValue) {
    setState(() => value = newValue);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 360,
          child: Form(
            key: widget.formKey,
            child: WsDropdownFormField<String>(
              semanticsIdentifier: 'test.dropdown',
              headerLabel: 'Opção',
              hintText: 'Selecione uma opção',
              value: value,
              items: _items,
              enabled: widget.enabled,
              validator: widget.validator,
              onChanged: (selected) {
                setState(() => value = selected);
                widget.onChanged?.call(selected);
              },
            ),
          ),
        ),
      ),
    );
  }
}

Future<GlobalKey<_DropdownHarnessState>> _pump(
  WidgetTester tester, {
  GlobalKey<FormState>? formKey,
  FormFieldValidator<String>? validator,
  ValueChanged<String>? onChanged,
  String? initialValue,
  bool enabled = true,
}) async {
  final stateKey = GlobalKey<_DropdownHarnessState>();
  await pumpAppWidget(
    tester,
    _DropdownHarness(
      key: stateKey,
      formKey: formKey,
      validator: validator,
      onChanged: onChanged,
      initialValue: initialValue,
      enabled: enabled,
    ),
  );
  await tester.pumpAndSettle();
  return stateKey;
}

DropdownButton<String> _button(WidgetTester tester) =>
    tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>));

String _optionId(String key) => 'test.dropdown.$key';

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.bySemanticsIdentifier('test.dropdown'));
  await tester.pumpAndSettle();
}

/// O nó de semântica da opção envolve o conteúdo (texto/ícone), que não é
/// hit-testable: o toque é recebido pelo InkWell do item, logo acima. Por isso
/// o aviso "would not hit test" é esperado e fica silenciado.
Future<void> _tapOption(WidgetTester tester, String key) async {
  await tester.tap(
    find.bySemanticsIdentifier(_optionId(key)),
    warnIfMissed: false,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('render', () {
    testWidgets('mostra rótulo, hint e opções ricas', (tester) async {
      await _pump(tester);

      expect(find.text('Opção'), findsOneWidget);
      expect(find.text('Selecione uma opção'), findsOneWidget);
      expect(find.bySemanticsIdentifier('test.dropdown'), findsOneWidget);
      expect(_button(tester).value, isNull);
      expect(_button(tester).items, hasLength(_items.length));

      await _openMenu(tester);

      final first = find.bySemanticsIdentifier(_optionId('a'));
      expect(first, findsOneWidget);
      expect(
        find.descendant(of: first, matching: find.text('Opção A')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: first, matching: find.text('Primeira opção')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: first,
          matching: find.byIcon(Icons.check_circle_outline),
        ),
        findsOneWidget,
      );
    });

    testWidgets('item selecionado mostra o check no menu', (tester) async {
      await _pump(tester, initialValue: 'b');
      await _openMenu(tester);

      final selected = find.bySemanticsIdentifier(_optionId('b'));
      expect(
        find.descendant(of: selected, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );

      final other = find.bySemanticsIdentifier(_optionId('a'));
      expect(
        find.descendant(of: other, matching: find.byIcon(Icons.check)),
        findsNothing,
      );
    });

    testWidgets('dropdown desabilitado não abre o menu', (tester) async {
      await _pump(tester, enabled: false);

      expect(
        tester
            .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
            .onChanged,
        isNull,
      );
      await _openMenu(tester);
      expect(find.bySemanticsIdentifier(_optionId('a')), findsNothing);
    });
  });

  group('seleção', () {
    testWidgets('escolher uma opção devolve o valor pelo onChanged', (
      tester,
    ) async {
      final selected = <String>[];
      await _pump(tester, onChanged: selected.add);

      await _openMenu(tester);
      await _tapOption(tester, 'b');

      expect(selected, ['b']);
      expect(_button(tester).value, 'b');
    });

    testWidgets('opção desabilitada continua semântica e não é selecionável', (
      tester,
    ) async {
      final selected = <String>[];
      await _pump(tester, onChanged: selected.add);

      await _openMenu(tester);
      final disabled = find.bySemanticsIdentifier(_optionId('c'));
      expect(disabled, findsOneWidget);

      await _tapOption(tester, 'c');

      expect(selected, isEmpty);
      expect(_button(tester).value, isNull);
      // O menu continua aberto depois do toque na opção desabilitada.
      expect(find.bySemanticsIdentifier(_optionId('c')), findsOneWidget);
    });
  });

  group('valor controlado', () {
    testWidgets('mudança externa do value reflete na UI depois do 1º build', (
      tester,
    ) async {
      final stateKey = await _pump(tester, initialValue: 'a');
      expect(_button(tester).value, 'a');

      stateKey.currentState!.setValueExternally('b');
      await tester.pump();
      expect(_button(tester).value, 'b');

      stateKey.currentState!.setValueExternally(null);
      await tester.pump();
      expect(_button(tester).value, isNull);
    });

    testWidgets('valor fora das opções não quebra o dropdown', (tester) async {
      await _pump(tester, initialValue: 'inexistente');

      expect(_button(tester).value, isNull);
    });
  });

  group('validação', () {
    testWidgets('valida o obrigatório e limpa o erro após a seleção', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      await _pump(
        tester,
        formKey: formKey,
        validator: FormValidators.selected<String>('Escolha uma opção'),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Escolha uma opção'), findsOneWidget);

      await _openMenu(tester);
      await _tapOption(tester, 'a');

      expect(formKey.currentState!.validate(), isTrue);
      await tester.pump();
      expect(find.text('Escolha uma opção'), findsNothing);
    });
  });

  group('semântica', () {
    testWidgets('expõe o id do gatilho e de cada opção', (tester) async {
      await _pump(tester);
      expect(find.bySemanticsIdentifier('test.dropdown'), findsOneWidget);

      await _openMenu(tester);

      expect(find.bySemanticsIdentifier(_optionId('a')), findsOneWidget);
      expect(find.bySemanticsIdentifier(_optionId('b')), findsOneWidget);
      expect(find.bySemanticsIdentifier(_optionId('c')), findsOneWidget);
    });

    testWidgets('usa a chave estável da opção quando informada', (
      tester,
    ) async {
      await _pump(tester);
      await _openMenu(tester);

      expect(
        find.bySemanticsIdentifier(_optionId('stable-key')),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier(_optionId('d')), findsNothing);
    });
  });
}
