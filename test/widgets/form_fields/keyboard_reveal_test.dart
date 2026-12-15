import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/types_brands_models/types_brands_models.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:flutter_workshop_front/widgets/form_fields/multi_select_color_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/type_brand_model_autocomplete_form_field.dart';

import '../../support/widget_test_harness.dart';

const _size = Size(390, 844);
const _keyboard = 300.0;
const _appBar = 56.0;
const _fieldId = 'test.field';
final _field = find.bySemanticsIdentifier(_fieldId);
final _scrollView = find.byType(KeyboardRevealScrollView);

/// Doze opções que casam com a consulta "op".
final _names = [
  for (var i = 0; i < 12; i++) 'opção ${String.fromCharCode(97 + i)}',
];

Widget _searchable() => SearchableDropdownFormField<String>(
  semanticsIdentifier: _fieldId,
  searchFn: (_) async => _names,
  getName: (item) => item,
  getId: _names.indexOf,
  onAccept: (_) {},
);

Widget _type() => TypeBrandModelAutocompleteFormField<Type>(
  semanticsIdentifier: _fieldId,
  searchFn: (_) async => [
    for (final (i, name) in _names.indexed) Type(idType: i, type: name),
  ],
  createFn: (name) async => Type(idType: 99, type: name),
  getName: (item) => item.type,
  getId: (item) => item.idType,
  onAccept: (_) {},
);

Widget _colors() => MultiSelectColorField(
  semanticsIdentifier: _fieldId,
  suggestions: [
    for (final (i, name) in _names.indexed) ColorModel(idColor: i, color: name),
  ],
  selectedColors: const [],
  onCreateColor: (name) async => ColorModel(idColor: 99, color: name),
  onColorAdded: (_) {},
  onColorRemoved: (_) {},
);

final _fields = <String, Widget Function()>{
  'SearchableDropdownFormField': _searchable,
  'TypeBrandModelAutocompleteFormField': _type,
  'MultiSelectColorField': _colors,
};

Future<void> _pumpPage(
  WidgetTester tester,
  Widget field, {
  double before = 500,
  double after = 0,
}) => pumpAppWidget(
  tester,
  Scaffold(
    appBar: AppBar(toolbarHeight: _appBar),
    body: KeyboardRevealScrollView(
      child: Column(
        children: [
          SizedBox(height: before),
          field,
          TextFormField(key: const Key('other')),
          SizedBox(height: after),
        ],
      ),
    ),
  ),
  surfaceSize: _size,
);

/// Abre o teclado em passos, como o Android, para o `EditableText` também
/// tentar rolar até o cursor no meio da animação.
Future<void> _openKeyboard(WidgetTester tester) async {
  addTearDown(tester.view.resetViewInsets);
  for (var inset = 60.0; inset <= _keyboard; inset += 60) {
    tester.view.viewInsets = FakeViewPadding(bottom: inset);
    await tester.pump(const Duration(milliseconds: 30));
  }
  await tester.pumpAndSettle();
}

Future<void> _focusWithKeyboard(WidgetTester tester) async {
  await tester.tap(_field);
  await tester.pump();
  await _openKeyboard(tester);
}

ScrollPosition _position(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(of: _scrollView, matching: find.byType(Scrollable)).first,
    )
    .position;

double _fieldTop(WidgetTester tester) => tester.getTopLeft(_field).dy;

void main() {
  for (final MapEntry(key: name, value: build) in _fields.entries) {
    group(name, () {
      testWidgets('no fim da página, sobe ao topo com o teclado aberto', (
        tester,
      ) async {
        await _pumpPage(tester, build());
        expect(_fieldTop(tester), greaterThan(500));

        await _focusWithKeyboard(tester);

        expect(_fieldTop(tester), closeTo(_appBar + 4, 12));
      });

      testWidgets('a lista passa de 200 px e termina acima do teclado', (
        tester,
      ) async {
        await _pumpPage(tester, build());
        await _focusWithKeyboard(tester);
        await tester.enterText(
          find.descendant(of: _field, matching: find.byType(EditableText)),
          'op',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        final panel = tester.getRect(
          find
              .ancestor(
                of: find.text('Opção A'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(panel.height, greaterThan(300));
        expect(panel.bottom, lessThanOrEqualTo(_size.height - _keyboard));
      });

      testWidgets('sem teclado virtual, não rola e a lista para em 200 px', (
        tester,
      ) async {
        await _pumpPage(tester, build(), before: 100, after: 1500);
        final top = _fieldTop(tester);

        await tester.tap(_field);
        await tester.enterText(
          find.descendant(of: _field, matching: find.byType(EditableText)),
          'op',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(_fieldTop(tester), top);
        final panel = tester.getSize(
          find
              .ancestor(
                of: find.text('Opção A'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(panel.height, lessThanOrEqualTo(200));
        expect(panel.height, greaterThan(190));
      });
    });
  }

  group('campo de texto comum', () {
    testWidgets('sobe ao topo com o rótulo visível', (tester) async {
      await _pumpPage(
        tester,
        const CustomTextField(
          semanticsIdentifier: _fieldId,
          headerLabel: 'Rótulo',
        ),
      );
      await _focusWithKeyboard(tester);

      expect(
        tester.getTopLeft(find.text('Rótulo')).dy,
        closeTo(_appBar + 4, 4),
      );
    });

    testWidgets('sobe ao topo mesmo sem KeyboardRevealTarget', (tester) async {
      await _pumpPage(tester, const SizedBox());
      final field = find.byKey(const Key('other'));

      await tester.tap(field);
      await _openKeyboard(tester);

      expect(tester.getTopLeft(field).dy, closeTo(_appBar + 4, 4));
    });

    testWidgets('só de leitura não sobe', (tester) async {
      await _pumpPage(
        tester,
        const CustomTextField(semanticsIdentifier: _fieldId, readOnly: true),
        before: 100,
        after: 1500,
      );
      await _focusWithKeyboard(tester);

      expect(_position(tester).pixels, 0);
    });

    testWidgets('mais alto que a área visível: o cursor fica à vista', (
      tester,
    ) async {
      final controller = TextEditingController(
        text: List.filled(60, 'linha').join('\n'),
      );
      addTearDown(controller.dispose);
      await _pumpPage(
        tester,
        CustomTextField(
          semanticsIdentifier: _fieldId,
          controller: controller,
          maxLines: 60,
        ),
        before: 40,
      );
      await tester.tapAt(const Offset(100, 800));
      await tester.pump();
      // De uma vez: o campo já não cabe quando a rolagem começa.
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard);
      await tester.pumpAndSettle();

      final editable = tester.state<EditableTextState>(
        find.descendant(of: _field, matching: find.byType(EditableText)),
      );
      final caret = editable.renderEditable.getLocalRectForCaret(
        controller.selection.extent,
      );
      final bottom = editable.renderEditable.localToGlobal(caret.bottomLeft).dy;
      expect(bottom, lessThanOrEqualTo(_size.height - _keyboard));
      expect(bottom, greaterThan(_appBar));
    });
  });

  group('espaço reservado no fim', () {
    testWidgets('some ao escolher um item', (tester) async {
      await _pumpPage(tester, _searchable());
      final maxBefore = _position(tester).maxScrollExtent;
      await _focusWithKeyboard(tester);
      await tester.enterText(find.byType(EditableText).first, 'op');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Opção A'));
      await tester.pump();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      expect(_position(tester).maxScrollExtent, maxBefore);
      expect(_position(tester).pixels, lessThanOrEqualTo(maxBefore));
    });

    testWidgets('some ao fechar o teclado com o campo ainda em foco', (
      tester,
    ) async {
      await _pumpPage(tester, _searchable());
      final maxBefore = _position(tester).maxScrollExtent;
      await _focusWithKeyboard(tester);
      expect(_position(tester).pixels, greaterThan(400));

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      expect(_position(tester).maxScrollExtent, maxBefore);

      await _openKeyboard(tester);
      expect(_fieldTop(tester), closeTo(_appBar + 4, 12));
    });

    testWidgets('é só o necessário para o campo ficar no topo', (tester) async {
      await _pumpPage(tester, _searchable());
      await _focusWithKeyboard(tester);

      final position = _position(tester);
      expect(position.maxScrollExtent, closeTo(position.pixels, 1));
    });

    testWidgets('não é criado quando há conteúdo abaixo', (tester) async {
      await _pumpPage(tester, _searchable(), after: 1500);
      final contentBefore =
          _position(tester).maxScrollExtent +
          _position(tester).viewportDimension;
      await _focusWithKeyboard(tester);

      final position = _position(tester);
      expect(_fieldTop(tester), closeTo(_appBar + 4, 12));
      expect(
        position.maxScrollExtent + position.viewportDimension,
        contentBefore,
      );
    });

    testWidgets('some quando o campo sai da tela em foco', (tester) async {
      Widget page({required bool showField}) => MaterialApp(
        home: Scaffold(
          body: KeyboardRevealScrollView(
            child: Column(
              children: [
                const SizedBox(height: 500),
                if (showField) _searchable(),
              ],
            ),
          ),
        ),
      );
      configureDesktopTestViewport(tester, size: _size);
      await tester.pumpWidget(page(showField: true));
      await _focusWithKeyboard(tester);

      await tester.pumpWidget(page(showField: false));
      await tester.pumpAndSettle();

      expect(_position(tester).maxScrollExtent, 0);
    });
  });

  testWidgets('o usuário rola livremente com o campo em foco', (tester) async {
    await _pumpPage(tester, _searchable(), after: 1500);
    await _focusWithKeyboard(tester);
    final revealed = _position(tester).pixels;

    await tester.drag(_scrollView, const Offset(0, 200));
    await tester.pumpAndSettle();
    final dragged = _position(tester).pixels;
    expect(dragged, lessThan(revealed - 100));

    // Barra de sugestões do teclado muda a altura: não puxa de volta.
    tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard - 20);
    await tester.pumpAndSettle();
    expect(_position(tester).pixels, closeTo(dragged, 1));
  });

  testWidgets('trocar entre dois campos leva o novo ao topo', (tester) async {
    await _pumpPage(
      tester,
      Column(
        children: [
          _searchable(),
          const SizedBox(height: 80),
          SearchableDropdownFormField<String>(
            semanticsIdentifier: 'test.second',
            searchFn: (_) async => _names,
            getName: (item) => item,
            getId: _names.indexOf,
            onAccept: (_) {},
          ),
        ],
      ),
    );
    await _focusWithKeyboard(tester);
    final second = find.bySemanticsIdentifier('test.second');

    await tester.tap(second);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(second).dy, closeTo(_appBar + 4, 12));

    await tester.ensureVisible(_field);
    await tester.pumpAndSettle();
    await tester.tap(_field);
    await tester.pumpAndSettle();
    expect(_fieldTop(tester), closeTo(_appBar + 4, 12));
  });

  testWidgets('em um WsDialog curto, sobe ao topo do corpo do diálogo', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      Scaffold(
        body: WsDialog(
          title: 'Diálogo',
          semanticsPrefix: 'test.dialog',
          body: Column(children: [const SizedBox(height: 120), _searchable()]),
        ),
      ),
      surfaceSize: _size,
    );
    final heightBefore = tester.getSize(_scrollView).height;

    await _focusWithKeyboard(tester);
    expect(
      _fieldTop(tester),
      closeTo(tester.getTopLeft(_scrollView).dy + 4, 12),
    );

    FocusManager.instance.primaryFocus!.unfocus();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(tester.getSize(_scrollView).height, heightBefore);
  });
}
