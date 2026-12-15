import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_cnpj_formatter.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_flag_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_section_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../support/golden_harness.dart';

Future<void> _loadMaterialIconsFont() async {
  final candidates = <String>[];
  final envRoot = Platform.environment['FLUTTER_ROOT'];
  if (envRoot != null && envRoot.isNotEmpty) {
    candidates.add(
      '$envRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  }
  for (final dir in (Platform.environment['PATH'] ?? '').split(':')) {
    if (dir.isEmpty) continue;
    final flutterBin = File('$dir/flutter');
    if (!flutterBin.existsSync()) continue;
    try {
      final resolved = flutterBin.resolveSymbolicLinksSync();
      final root = Directory(resolved).parent.parent.path;
      candidates.add(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
    } catch (_) {
      // Ignora entradas inválidas do PATH.
    }
  }
  for (final path in candidates) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
    await loader.load();
    return;
  }
}

void registerPrimitivesGoldenTests() {
  setUpAll(() async {
    await loadGoldenFonts();
    await _loadMaterialIconsFont();
  });

  Future<void> golden(
    WidgetTester tester,
    Finder finder,
    String file, {
    Size size = const Size(900, 560),
  }) async {
    final previousComparator = goldenFileComparator;
    goldenFileComparator = installGoldenComparator();
    addTearDown(() => goldenFileComparator = previousComparator);
    await expectLater(finder, matchesGoldenFile(file));
  }

  testWidgets('primitives_buttons', (tester) async {
    await pumpGoldenWidget(
      tester,
      size: const Size(900, 360),
      child: const _GoldenShell(
        rootKey: Key('primitives-buttons-root'),
        child: _ButtonsShowcase(),
      ),
    );

    await golden(
      tester,
      find.byKey(const Key('primitives-buttons-root')),
      'primitives_buttons.png',
    );
  });

  testWidgets('primitives_inputs', (tester) async {
    final formKey = GlobalKey<FormState>();
    await pumpGoldenWidget(
      tester,
      size: const Size(920, 560),
      child: _GoldenShell(
        rootKey: const Key('primitives-inputs-root'),
        child: _InputsShowcase(formKey: formKey),
      ),
    );

    await tester.tap(find.byType(TextFormField).at(1));
    await tester.pump();
    formKey.currentState!.validate();
    await tester.pumpAndSettle();

    await golden(
      tester,
      find.byKey(const Key('primitives-inputs-root')),
      'primitives_inputs.png',
      size: const Size(920, 560),
    );
  });

  testWidgets('primitives_cards', (tester) async {
    await pumpGoldenWidget(
      tester,
      size: const Size(900, 520),
      child: const _GoldenShell(
        rootKey: Key('primitives-cards-root'),
        child: _CardsShowcase(),
      ),
    );

    await golden(
      tester,
      find.byKey(const Key('primitives-cards-root')),
      'primitives_cards.png',
    );
  });

  testWidgets('primitives_badges', (tester) async {
    await pumpGoldenWidget(
      tester,
      size: const Size(900, 420),
      child: const _GoldenShell(
        rootKey: Key('primitives-badges-root'),
        child: _BadgesShowcase(),
      ),
    );

    await golden(
      tester,
      find.byKey(const Key('primitives-badges-root')),
      'primitives_badges.png',
    );
  });

  testWidgets('primitives_pills', (tester) async {
    await pumpGoldenWidget(
      tester,
      size: const Size(900, 260),
      child: const _GoldenShell(
        rootKey: Key('primitives-pills-root'),
        child: _PillsShowcase(),
      ),
    );

    await golden(
      tester,
      find.byKey(const Key('primitives-pills-root')),
      'primitives_pills.png',
      size: const Size(900, 260),
    );
  });

  testWidgets('primitives_dialog', (tester) async {
    final previousComparator = goldenFileComparator;
    goldenFileComparator = installGoldenComparator();
    addTearDown(() => goldenFileComparator = previousComparator);

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const rootKey = Key('primitives-dialog-root');
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: WsTheme.light(disablePageTransitions: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.noScaling),
          child: RepaintBoundary(key: rootKey, child: child!),
        ),
        home: Scaffold(
          backgroundColor: WsColors.surfaceSubtle,
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => WsDialog(
                    title: 'Unificar aparelhos',
                    subtitle:
                        '2 aparelhos selecionados • mesmo número de série',
                    icon: Symbols.merge,
                    semanticsPrefix: 'golden.dialog',
                    body: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        WsDialogCallout(
                          icon: Symbols.info,
                          child: Text(
                            'O aparelho escolhido como destino mantém o código e recebe o histórico dos duplicados.',
                          ),
                        ),
                        WsDialogSummaryList(
                          items: [
                            WsDialogSummaryItem(label: 'OS', value: 'OS-0001'),
                            WsDialogSummaryItem(
                              label: 'Cliente',
                              value: 'Maria Fernanda Silva',
                            ),
                          ],
                        ),
                      ],
                    ),
                    secondaryAction: const WsDialogAction(
                      label: 'Cancelar',
                      semanticsIdentifier: 'golden.dialog.cancel',
                      onPressed: null,
                    ),
                    primaryAction: WsDialogAction(
                      label: 'Unificar',
                      icon: Symbols.call_merge,
                      semanticsIdentifier: 'golden.dialog.submit',
                      onPressed: () {},
                    ),
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(rootKey),
      matchesGoldenFile('primitives_dialog.png'),
    );
  });
}

class _GoldenShell extends StatelessWidget {
  final Key rootKey;
  final Widget child;

  const _GoldenShell({required this.rootKey, required this.child});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: rootKey,
      child: Material(
        color: WsColors.surfaceSubtle,
        child: Padding(padding: const EdgeInsets.all(24), child: child),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: WsTextStyles.headlineMd.copyWith(color: WsColors.textPrimary),
    );
  }
}

class _ButtonsShowcase extends StatelessWidget {
  const _ButtonsShowcase();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const _SectionTitle('Primitivos — Botões'),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.add),
              label: const Text('Nova OS'),
            ),
            FilledButton(onPressed: () {}, child: const Text('Salvar')),
            const FilledButton(onPressed: null, child: Text('Desabilitado')),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.refresh),
              label: const Text('Limpar'),
            ),
            OutlinedButton(onPressed: () {}, child: const Text('Cancelar')),
            const OutlinedButton(onPressed: null, child: Text('Desabilitado')),
            TextButton(onPressed: () {}, child: const Text('Ver todas')),
            TextButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Link com ícone'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: WsColors.danger,
                foregroundColor: WsColors.onPrimary,
              ),
              onPressed: () {},
              icon: const Icon(Icons.delete_outline),
              label: const Text('Excluir'),
            ),
            ElevatedButton(onPressed: () {}, child: const Text('Elevado')),
          ],
        ),
      ],
    );
  }
}

class _InputsShowcase extends StatelessWidget {
  final GlobalKey<FormState> formKey;

  const _InputsShowcase({required this.formKey});

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          const _SectionTitle('Primitivos — Inputs'),
          Wrap(
            spacing: 20,
            runSpacing: 16,
            children: [
              const SizedBox(
                width: 260,
                child: CustomTextField(
                  headerLabel: 'Nome completo *',
                  hintText: 'Ex.: Maria da Silva',
                  value: 'Maria Fernanda Silva',
                ),
              ),
              const SizedBox(
                width: 260,
                child: CustomTextField(
                  headerLabel: 'E-mail em foco',
                  hintText: 'cliente@exemplo.com',
                  value: 'maria@exemplo.com',
                ),
              ),
              SizedBox(
                width: 260,
                child: CustomTextField(
                  headerLabel: 'Campo com erro',
                  hintText: 'Obrigatório',
                  validator: (_) => 'Informe um valor válido',
                ),
              ),
              const SizedBox(
                width: 260,
                child: CustomTextField(
                  headerLabel: 'Desabilitado',
                  value: 'Somente leitura',
                  enabled: false,
                ),
              ),
              SizedBox(
                width: 260,
                child: CustomTextField(
                  headerLabel: 'CPF/CNPJ *',
                  hintText: '000.000.000-00',
                  value: '123.456.789-09',
                  inputFormatters: [CpfCnpjFormatter()],
                ),
              ),
              const SizedBox(
                width: 260,
                child: CustomTextField(
                  headerLabel: 'Observação',
                  hintText: 'Ex.: Prefere contato por WhatsApp',
                  maxLength: 500,
                ),
              ),
              SizedBox(
                width: 260,
                child: WsDropdownFormField<String>(
                  headerLabel: 'Forma de pagamento',
                  value: 'PIX',
                  items: const [
                    WsDropdownOption(value: 'PIX', label: 'PIX'),
                    WsDropdownOption(value: 'CREDITO', label: 'Crédito'),
                  ],
                  onChanged: (_) {},
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardsShowcase extends StatelessWidget {
  const _CardsShowcase();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const _SectionTitle('Primitivos — Cards'),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              const WsSectionCard(
                icon: Icons.person_outline,
                title: 'Identificação',
                subtitle: 'Nome completo, CPF/CNPJ e sexo do cliente',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Text('Maria Fernanda Silva'),
                    Text('CPF 123.456.789-09 • Feminino'),
                  ],
                ),
              ),
              WsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text(
                      'OS-0001',
                      style: WsTextStyles.monoSm.copyWith(
                        color: WsColors.textMuted,
                      ),
                    ),
                    Text(
                      'Celular Samsung Galaxy S23',
                      style: WsTextStyles.titleSm.copyWith(
                        color: WsColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Tela trincada após queda',
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BadgesShowcase extends StatelessWidget {
  const _BadgesShowcase();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const _SectionTitle('Primitivos — Badges e selos'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final status in StatusEnum.selectableValues)
              WsStatusBadge(status: status),
          ],
        ),
        const Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            WsFlagBadge.urgent(compact: true),
            WsFlagBadge.urgent(),
            WsFlagBadge.revision(compact: true),
            WsFlagBadge.revision(),
            WsWarrantyBadge(),
            WsWarrantyBadge(label: 'Garantia vencida', expired: true),
            WsDeviceCodeBadge(code: 'AP-0006'),
          ],
        ),
      ],
    );
  }
}

class _PillsShowcase extends StatelessWidget {
  const _PillsShowcase();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const _SectionTitle('Primitivos — Pills de ordenação'),
        WsSortPills<String>(
          options: const [
            WsSortPillOption(
              value: 'entry',
              label: 'Entrada',
              semanticsIdentifier: 'golden.sort.entry',
            ),
            WsSortPillOption(
              value: 'customer',
              label: 'Cliente',
              semanticsIdentifier: 'golden.sort.customer',
            ),
            WsSortPillOption(
              value: 'status',
              label: 'Status',
              semanticsIdentifier: 'golden.sort.status',
            ),
          ],
          selectedValue: 'entry',
          ascending: true,
          onSelect: (_) {},
        ),
        WsSortPills<String>(
          compact: true,
          options: const [
            WsSortPillOption(
              value: 'entry',
              label: 'Entrada',
              semanticsIdentifier: 'golden.sort.compact.entry',
            ),
            WsSortPillOption(
              value: 'status',
              label: 'Status',
              semanticsIdentifier: 'golden.sort.compact.status',
            ),
          ],
          selectedValue: 'status',
          ascending: false,
          onSelect: (_) {},
        ),
      ],
    );
  }
}
