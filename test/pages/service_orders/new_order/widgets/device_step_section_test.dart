import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/models/types_brands_models/types_brands_models.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_catalog_repository.dart';
import '../../../../support/fixtures/page_fixture.dart';
import '../../../../support/widget_test_harness.dart';

void main() {
  const customer = NewOrderCustomer(
    id: 1,
    name: 'Ana Beatriz',
    phone: '15999998888',
  );

  Future<void> pumpSection(
    WidgetTester tester, {
    required NewDeviceDraft? draft,
    required void Function(NewDeviceDraft draft) onConfirm,
    FakeCatalogRepository? catalog,
    List<NewOrderDevice> customerDevices = const [],
    OperationalAlerts? operationalAlerts,
    Size surfaceSize = const Size(1920, 1080),
    TextScaler? textScaler,
  }) async {
    await pumpAppWidget(
      tester,
      surfaceSize: surfaceSize,
      textScaler: textScaler,
      scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
      MultiProvider(
        providers: [
          Provider<CatalogRepository>.value(
            value: catalog ?? FakeCatalogRepository(),
          ),
          Provider<NewOrderCatalog>.value(value: const NewOrderCatalog()),
        ],
        child: Scaffold(
          body: SingleChildScrollView(
            child: DeviceStepSection(
              customer: customer,
              customerDevices: customerDevices,
              selectedDevice: null,
              newDeviceDraft: draft,
              showNewDeviceForm: true,
              operationalAlerts: operationalAlerts,
              onSelectExistingDevice: (_) {},
              onOpenExistingOrder: (_) {},
              onCloneDevice: (_) {},
              onOpenBlankNewDevice: () {},
              onCancelNewDevice: () {},
              onConfirmNewDevice: onConfirm,
              onBackToCustomer: () {},
            ),
          ),
        ),
      ),
    );
  }

  Future<void> tapConfirm(WidgetTester tester) async {
    final confirm = find.bySemanticsIdentifier('newOrder.confirmNewDevice');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
  }

  testWidgets('texto digitado sem seleção não avança o formulário', (
    tester,
  ) async {
    final confirmed = <NewDeviceDraft>[];

    await pumpSection(
      tester,
      draft: NewDeviceDraft(),
      onConfirm: confirmed.add,
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.bySemanticsIdentifier('newOrder.newDeviceType'),
      'Lava',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    await tapConfirm(tester);

    expect(find.text('Selecione um tipo de aparelho'), findsOneWidget);
    expect(confirmed, isEmpty);
  });

  testWidgets('item escolhido libera o campo de tipo para o próximo erro', (
    tester,
  ) async {
    final catalog = FakeCatalogRepository()
      ..onSearchTypes =
          (query, {page = 0, size = 15, forceRefresh = false}) async =>
              Ok(makePage([Type(idType: 1, type: 'Lavadora')]));

    await pumpSection(
      tester,
      draft: NewDeviceDraft(),
      onConfirm: (_) {},
      catalog: catalog,
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.bySemanticsIdentifier('newOrder.newDeviceType'),
      'Lava',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier('newOrder.newDeviceType.1'));
    await tester.pumpAndSettle();

    await tapConfirm(tester);

    expect(find.text('Selecione um tipo de aparelho'), findsNothing);
    expect(find.text('Selecione uma marca'), findsOneWidget);
  });

  testWidgets('clonar aparelho restaura as seleções do catálogo', (
    tester,
  ) async {
    final confirmed = <NewDeviceDraft>[];

    await pumpSection(
      tester,
      draft: NewDeviceDraft(
        typeId: 1,
        type: 'Lavadora',
        brandId: 2,
        brand: 'LG',
        modelId: 3,
        model: 'Lavadora Turbo',
        colors: ['Branco'],
        label: 'Clone E2E',
        clonedFromExisting: true,
        sourceApCode: 'AP-7',
      ),
      onConfirm: confirmed.add,
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('newOrder.newDeviceType.clear'),
      findsOneWidget,
    );

    await tapConfirm(tester);

    expect(find.text('Selecione um tipo de aparelho'), findsNothing);
    expect(find.text('Selecione uma marca'), findsNothing);
    expect(find.text('Selecione um modelo'), findsNothing);
    expect(confirmed.single.typeId, 1);
    expect(confirmed.single.type, 'Lavadora');
    expect(confirmed.single.brand, 'LG');
    expect(confirmed.single.model, 'Lavadora Turbo');
  });

  group('identificação do aparelho', () {
    NewDeviceDraft selectedDraft() => NewDeviceDraft(
      typeId: 1,
      type: 'Lavadora',
      brandId: 2,
      brand: 'LG',
      modelId: 3,
      model: 'Lavadora Turbo',
      colors: ['Branco'],
    );

    const identical = NewOrderDevice(
      customerDeviceId: 9,
      apCode: 'AP-0009',
      customerId: 1,
      typeId: 1,
      type: 'Lavadora',
      brandId: 2,
      brand: 'LG',
      modelId: 3,
      model: 'Lavadora Turbo',
      colors: ['Branco'],
      label: '',
      physicalNotes: '',
      inWarranty: false,
    );

    testWidgets('fica escondida e opcional sem aparelho igual do cliente', (
      tester,
    ) async {
      final confirmed = <NewDeviceDraft>[];

      await pumpSection(
        tester,
        draft: selectedDraft(),
        onConfirm: confirmed.add,
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.newDeviceLabel'),
        findsNothing,
      );
      expect(
        find.bySemanticsIdentifier('newOrder.addDeviceLabel'),
        findsOneWidget,
      );

      await tapConfirm(tester);

      expect(confirmed.single.label, isEmpty);
    });

    testWidgets('"Adicionar identificação" abre o campo opcional', (
      tester,
    ) async {
      await pumpSection(tester, draft: selectedDraft(), onConfirm: (_) {});
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsIdentifier('newOrder.addDeviceLabel'));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.newDeviceLabel'),
        findsOneWidget,
      );
      expect(find.text('Identificação / Etiqueta (opcional)'), findsOneWidget);
    });

    testWidgets('é obrigatória quando o cliente já tem aparelho igual', (
      tester,
    ) async {
      final confirmed = <NewDeviceDraft>[];

      await pumpSection(
        tester,
        draft: selectedDraft(),
        onConfirm: confirmed.add,
        customerDevices: const [identical],
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.addDeviceLabel'),
        findsNothing,
      );

      await tapConfirm(tester);

      expect(
        find.text(
          'Informe uma identificação para diferenciar os aparelhos iguais',
        ),
        findsOneWidget,
      );
      expect(confirmed, isEmpty);
    });
  });

  testWidgets('não mostra o ciclo médio na etapa do aparelho', (tester) async {
    final catalog = FakeCatalogRepository()
      ..onSearchTypes =
          (query, {page = 0, size = 15, forceRefresh = false}) async =>
              Ok(makePage([Type(idType: 1, type: 'Lavadora')]));

    await pumpSection(
      tester,
      draft: NewDeviceDraft(),
      onConfirm: (_) {},
      catalog: catalog,
      operationalAlerts: const OperationalAlerts(
        averageRepairDays: 4.2,
        averageRepairDaysByDeviceType: [
          AverageRepairDaysByDeviceType(
            deviceTypeId: 1,
            deviceTypeName: 'Lavadora',
            averageDays: 2,
            sampleCount: 3,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('newOrder.repairCycle.deviceType'),
      findsNothing,
    );

    await tester.enterText(
      find.bySemanticsIdentifier('newOrder.newDeviceType'),
      'Lava',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('newOrder.newDeviceType.1'));
    await tester.pumpAndSettle();

    // WORKS-20: o ciclo médio só aparece na etapa "Dados da OS".
    expect(
      find.bySemanticsIdentifier('newOrder.repairCycle.deviceType'),
      findsNothing,
    );
  });

  group('prevenção de duplicatas do catálogo', () {
    const electrolux = CatalogMatch(
      id: 12,
      name: 'electrolux',
      deviceCount: 873,
    );
    const eletro = CatalogMatch(id: 3, name: 'eletro', deviceCount: 1);
    const typeId = 'newOrder.newDeviceType';
    const brandId = 'newOrder.newDeviceBrand';
    const modelId = 'newOrder.newDeviceModel';
    const dialogId = 'newOrder.similarDialog';

    Finder byId(String id) => find.bySemanticsIdentifier(id);

    late FakeCatalogRepository catalog;
    late List<(CatalogKind, String, int?)> checks;
    late List<String> created;
    late List<NewDeviceDraft> confirmed;
    late Future<Result<CatalogSimilarity>> Function() answerCheck;
    late Future<void> Function() beforeCreate;

    setUp(() {
      checks = [];
      created = [];
      confirmed = [];
      answerCheck = () async => const Ok(CatalogSimilarity());
      beforeCreate = () async {};
      catalog = FakeCatalogRepository()
        ..onSearchTypes =
            ((query, {page = 0, size = 15, forceRefresh = false}) async =>
                Ok(makePage([Type(idType: 1, type: 'ventilador')])))
        ..onSearchBrands =
            ((query, {page = 0, size = 15, forceRefresh = false}) async =>
                Ok(makePage([Brand(idBrand: 12, brand: 'electrolux')])))
        ..onSearchModels =
            ((
              type,
              brand,
              query, {
              page = 0,
              size = 15,
              forceRefresh = false,
            }) => Future.value(Ok(makePage(<Model>[]))))
        ..onFindSimilar = (kind, name, {brandId}) {
          checks.add((kind, name, brandId));
          return answerCheck();
        }
        ..onCreateType = (name) async {
          created.add('type:$name');
          await beforeCreate();
          return Ok(Type(idType: 90, type: name));
        }
        ..onCreateBrand = (name) async {
          created.add('brand:$name');
          await beforeCreate();
          return Ok(Brand(idBrand: 91, brand: name));
        }
        ..onCreateModel = (name) async {
          created.add('model:$name');
          await beforeCreate();
          return Ok(Model(idModel: 92, model: name));
        };
    });

    NewDeviceDraft withType() =>
        NewDeviceDraft(typeId: 1, type: 'ventilador', colors: ['Branco']);
    NewDeviceDraft withBrand() => NewDeviceDraft(
      typeId: 1,
      type: 'ventilador',
      brandId: 12,
      brand: 'electrolux',
      colors: ['Branco'],
    );

    Future<void> pumpForm(
      WidgetTester tester,
      NewDeviceDraft draft, {
      Size surfaceSize = const Size(1280, 900),
      TextScaler? textScaler,
    }) async {
      await pumpSection(
        tester,
        draft: draft,
        onConfirm: confirmed.add,
        catalog: catalog,
        surfaceSize: surfaceSize,
        textScaler: textScaler,
      );
      await tester.pumpAndSettle();
    }

    Future<void> type(WidgetTester tester, String field, String text) async {
      await tester.enterText(byId(field), text);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    Future<void> tapCreate(WidgetTester tester, String field) async {
      await tester.tap(byId('$field.create'));
      await tester.pump();
    }

    String textOf(WidgetTester tester, String field) => tester
        .widget<EditableText>(
          find.descendant(of: byId(field), matching: find.byType(EditableText)),
        )
        .controller
        .text;

    bool isSelected(WidgetTester tester, String field) => tester
        .widget<EditableText>(
          find.descendant(of: byId(field), matching: find.byType(EditableText)),
        )
        .readOnly;

    bool hasFocus(WidgetTester tester, String field) => tester
        .widget<EditableText>(
          find.descendant(of: byId(field), matching: find.byType(EditableText)),
        )
        .focusNode
        .hasFocus;

    Future<void> dismissMessage(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }

    group('diálogo de parecidos', () {
      setUp(() {
        answerCheck = () async =>
            const Ok(CatalogSimilarity(similar: [electrolux, eletro]));
      });

      Future<void> openBrandDialog(WidgetTester tester) async {
        await pumpForm(tester, withType());
        await type(tester, brandId, 'eletrolux');
        await tapCreate(tester, brandId);
        await tester.pumpAndSettle();
        expect(byId(dialogId), findsOneWidget);
      }

      testWidgets('usar a existente seleciona e não cria', (tester) async {
        await openBrandDialog(tester);

        await tester.tap(byId('$dialogId.option.12'));
        await tester.pumpAndSettle();

        expect(byId(dialogId), findsNothing);
        expect(checks, [(CatalogKind.brand, 'eletrolux', null)]);
        expect(created, isEmpty);
        expect(textOf(tester, brandId), 'Electrolux');
        expect(isSelected(tester, brandId), isTrue);
        expect(find.text('Marca criada com sucesso'), findsNothing);
      });

      testWidgets('criar mesmo assim cria uma vez e avisa', (tester) async {
        await openBrandDialog(tester);

        await tester.tap(byId('$dialogId.createAnyway'));
        await tester.pumpAndSettle();

        expect(created, ['brand:eletrolux']);
        expect(isSelected(tester, brandId), isTrue);
        expect(find.text('Marca criada com sucesso'), findsOneWidget);
        await dismissMessage(tester);
      });

      for (final (how, close)
          in <(String, Future<void> Function(WidgetTester))>[
            ('Esc', (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape)),
            ('o botão', (tester) => tester.tap(byId('$dialogId.close'))),
          ]) {
        testWidgets('fechar com $how mantém o texto e devolve o foco', (
          tester,
        ) async {
          await openBrandDialog(tester);

          await close(tester);
          await tester.pumpAndSettle();

          expect(byId(dialogId), findsNothing);
          expect(textOf(tester, brandId), 'eletrolux');
          expect(isSelected(tester, brandId), isFalse);
          expect(hasFocus(tester, brandId), isTrue);
          expect(created, isEmpty);

          // Fechar libera uma nova tentativa.
          await tapCreate(tester, brandId);
          await tester.pumpAndSettle();
          expect(byId(dialogId), findsOneWidget);
          expect(checks, hasLength(2));
        });
      }

      testWidgets('Enter no campo abre o aviso; Enter de novo usa a primeira', (
        tester,
      ) async {
        await pumpForm(tester, withType());
        await type(tester, brandId, 'eletrolux');
        // Segunda opção do painel: "Criar nova marca".
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(byId(dialogId), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(textOf(tester, brandId), 'Electrolux');
        expect(created, isEmpty);
      });

      testWidgets('girar a tela com o aviso aberto mantém a escolha', (
        tester,
      ) async {
        await openBrandDialog(tester);

        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        await tester.tap(byId('$dialogId.option.12'));
        await tester.pumpAndSettle();

        expect(textOf(tester, brandId), 'Electrolux');
        expect(isSelected(tester, brandId), isTrue);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Enter mantido no botão de fechar não escolhe sugestão', (
        tester,
      ) async {
        await openBrandDialog(tester);
        Focus.of(
          tester.element(
            find.descendant(
              of: byId('$dialogId.close'),
              matching: find.byType(Icon),
            ),
          ),
        ).requestFocus();
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(byId(dialogId), findsNothing);
        expect(hasFocus(tester, brandId), isTrue);
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(textOf(tester, brandId), 'eletrolux');
        expect(isSelected(tester, brandId), isFalse);
      });

      testWidgets('modelo envia a marca selecionada', (tester) async {
        answerCheck = () async => const Ok(
          CatalogSimilarity(
            similar: [CatalogMatch(id: 8, name: 'stk13', deviceCount: 4)],
          ),
        );
        await pumpForm(tester, withBrand());
        await type(tester, modelId, 'stk 1e');
        await tapCreate(tester, modelId);
        await tester.pumpAndSettle();
        await tester.tap(byId('$dialogId.option.8'));
        await tester.pumpAndSettle();

        expect(checks, [(CatalogKind.model, 'stk 1e', 12)]);
        await tapConfirm(tester);
        expect(confirmed.single.modelId, 8);
        expect(confirmed.single.typeId, 1);
        expect(created, isEmpty);
      });
    });

    testWidgets('Enter no campo preenchido não troca por sugestão antiga', (
      tester,
    ) async {
      catalog.onSearchBrands =
          (query, {page = 0, size = 15, forceRefresh = false}) async => Ok(
            makePage([
              Brand(idBrand: 12, brand: 'electrolux'),
              Brand(idBrand: 3, brand: 'eletro'),
            ]),
          );
      await pumpForm(tester, withType());
      await type(tester, brandId, 'el');
      await tester.tap(byId('$brandId.3'));
      await tester.pumpAndSettle();
      expect(textOf(tester, brandId), 'Eletro');

      tester
          .widget<EditableText>(
            find.descendant(
              of: byId(brandId),
              matching: find.byType(EditableText),
            ),
          )
          .focusNode
          .requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(textOf(tester, brandId), 'Eletro');
    });

    testWidgets('nome já cadastrado é selecionado sem criar nem avisar', (
      tester,
    ) async {
      answerCheck = () async =>
          const Ok(CatalogSimilarity(existing: electrolux));
      await pumpForm(tester, withType());
      await type(tester, brandId, 'eletrolux');
      await tapCreate(tester, brandId);
      await tester.pumpAndSettle();

      expect(byId(dialogId), findsNothing);
      expect(created, isEmpty);
      expect(textOf(tester, brandId), 'Electrolux');
      expect(isSelected(tester, brandId), isTrue);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('sem parecidos cria o tipo como antes', (tester) async {
      await pumpForm(tester, NewDeviceDraft());
      await type(tester, typeId, 'geladeira');
      await tapCreate(tester, typeId);
      await tester.pumpAndSettle();

      expect(checks, [(CatalogKind.type, 'geladeira', null)]);
      expect(created, ['type:geladeira']);
      expect(isSelected(tester, typeId), isTrue);
      expect(find.text('Tipo criado com sucesso'), findsOneWidget);
      await dismissMessage(tester);
    });

    testWidgets('falha na checagem cria como antes, sem erro', (tester) async {
      answerCheck = () async => const Err(NetworkFailure());
      await pumpForm(tester, withType());
      await type(tester, brandId, 'eletrolux');
      await tapCreate(tester, brandId);
      await tester.pumpAndSettle();

      expect(created, ['brand:eletrolux']);
      expect(find.text('Marca criada com sucesso'), findsOneWidget);
      expect(find.textContaining('Erro'), findsNothing);
      await dismissMessage(tester);
    });

    testWidgets('checagem lenta é abandonada em 3 s e cria como antes', (
      tester,
    ) async {
      final slow = Completer<Result<CatalogSimilarity>>();
      answerCheck = () => slow.future;
      await pumpForm(tester, withType());
      await type(tester, brandId, 'eletrolux');
      await tapCreate(tester, brandId);

      await tester.pump(const Duration(milliseconds: 2900));
      expect(created, isEmpty);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(created, ['brand:eletrolux']);
      expect(find.text('Marca criada com sucesso'), findsOneWidget);

      // A resposta atrasada não abre o diálogo.
      slow.complete(const Ok(CatalogSimilarity(similar: [electrolux])));
      await tester.pumpAndSettle();
      expect(byId(dialogId), findsNothing);
      await dismissMessage(tester);
    });

    group('uma operação por vez', () {
      testWidgets('segundo clique e Enter durante a checagem e a criação', (
        tester,
      ) async {
        final check = Completer<Result<CatalogSimilarity>>();
        final creation = Completer<void>();
        answerCheck = () => check.future;
        beforeCreate = () => creation.future;
        await pumpForm(tester, withType());
        await type(tester, brandId, 'eletrolux');

        await tapCreate(tester, brandId);
        await tapCreate(tester, brandId);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(checks, hasLength(1));
        expect(isSelected(tester, brandId), isFalse);

        check.complete(const Ok(CatalogSimilarity()));
        await tester.pump();
        await tapCreate(tester, brandId);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        creation.complete();
        await tester.pumpAndSettle();

        expect(checks, hasLength(1));
        expect(created, ['brand:eletrolux']);
        await dismissMessage(tester);
      });

      testWidgets('Enter duplo no campo', (tester) async {
        final check = Completer<Result<CatalogSimilarity>>();
        answerCheck = () => check.future;
        await pumpForm(tester, withType());
        await type(tester, brandId, 'eletrolux');
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        check.complete(const Ok(CatalogSimilarity()));
        await tester.pumpAndSettle();

        expect(checks, hasLength(1));
        expect(created, ['brand:eletrolux']);
        await dismissMessage(tester);
      });
    });

    group('resultado atrasado é descartado', () {
      late Completer<Result<CatalogSimilarity>> check;

      setUp(() {
        // Criado dentro do teste: no setUp ficaria fora do tempo simulado.
        answerCheck = () => (check = Completer()).future;
      });

      for (final (name, answer) in [
        ('parecidos', const CatalogSimilarity(similar: [electrolux])),
        ('existente', const CatalogSimilarity(existing: electrolux)),
        ('vazio', const CatalogSimilarity()),
      ]) {
        testWidgets('texto editado ($name)', (tester) async {
          await pumpForm(tester, withType());
          await type(tester, brandId, 'eletrolux');
          await tapCreate(tester, brandId);
          await type(tester, brandId, 'philips');

          check.complete(Ok(answer));
          await tester.pumpAndSettle();

          expect(byId(dialogId), findsNothing);
          expect(created, isEmpty);
          expect(textOf(tester, brandId), 'philips');
          expect(isSelected(tester, brandId), isFalse);
        });

        testWidgets('campo limpo ($name)', (tester) async {
          await pumpForm(tester, withType());
          await type(tester, brandId, 'eletrolux');
          await tapCreate(tester, brandId);
          await tester.tap(byId('$brandId.clear'));
          await tester.pump();

          check.complete(Ok(answer));
          await tester.pumpAndSettle();

          expect(byId(dialogId), findsNothing);
          expect(created, isEmpty);
          expect(textOf(tester, brandId), isEmpty);
        });

        testWidgets('marca trocada ($name)', (tester) async {
          await pumpForm(tester, withBrand());
          await type(tester, modelId, 'stk 1e');
          await tapCreate(tester, modelId);
          await tester.tap(byId('$brandId.clear'));
          await tester.pumpAndSettle();

          check.complete(Ok(answer));
          await tester.pumpAndSettle();

          expect(byId(dialogId), findsNothing);
          expect(created, isEmpty);
          expect(textOf(tester, modelId), isEmpty);
        });

        testWidgets('tela fechada ($name)', (tester) async {
          await pumpForm(tester, withType());
          await type(tester, brandId, 'eletrolux');
          await tapCreate(tester, brandId);
          await tester.pumpWidget(const SizedBox());

          check.complete(Ok(answer));
          await tester.pumpAndSettle();

          expect(created, isEmpty);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('texto editado durante a criação não seleciona nem avisa', (
        tester,
      ) async {
        final creation = Completer<void>();
        beforeCreate = () => creation.future;
        answerCheck = () async => const Ok(CatalogSimilarity());
        await pumpForm(tester, withType());
        await type(tester, brandId, 'eletrolux');
        await tapCreate(tester, brandId);
        await tester.pump();
        expect(created, hasLength(1));
        await type(tester, brandId, 'philips');

        creation.complete();
        await tester.pumpAndSettle();

        expect(textOf(tester, brandId), 'philips');
        expect(isSelected(tester, brandId), isFalse);
        expect(find.byType(SnackBar), findsNothing);
      });
    });

    group('modelos de outros tipos', () {
      final otherType = Model(
        idModel: 8,
        model: 'stk13',
        inSelectedType: false,
        typeNames: ['aspirador vertical', 'aspirador'],
      );

      void answerModels(List<Model> models) {
        catalog.onSearchModels =
            (type, brand, query, {page = 0, size = 15, forceRefresh = false}) =>
                Future.value(Ok(makePage(models)));
      }

      testWidgets('mostra onde é usado, mantém o tipo e não cria', (
        tester,
      ) async {
        answerModels([
          Model(idModel: 7, model: 'stk12', typeNames: ['ventilador']),
          otherType,
        ]);
        await pumpForm(tester, withBrand());
        await type(tester, modelId, 'stk');

        final detail = find.text('Usado em Aspirador Vertical, Aspirador');
        expect(detail, findsOneWidget);
        expect(find.textContaining('Usado em'), findsOneWidget);
        expect(tester.widget<Text>(detail).maxLines, 1);
        expect(tester.widget<Text>(detail).overflow, TextOverflow.ellipsis);

        await tester.tap(byId('$modelId.8'));
        await tester.pumpAndSettle();
        expect(textOf(tester, typeId), 'Ventilador');
        await tapConfirm(tester);

        expect(confirmed.single.typeId, 1);
        expect(confirmed.single.modelId, 8);
        expect(created, isEmpty);
        expect(checks, isEmpty);
      });

      testWidgets('o painel tem a altura do conteúdo', (tester) async {
        answerModels([otherType]);
        await pumpForm(tester, withBrand());
        await type(tester, modelId, 'stk13');

        final position = Scrollable.of(
          tester.element(find.textContaining('Usado em')),
        ).position;
        expect(position.maxScrollExtent, 0);
        expect(
          position.viewportDimension,
          tester.getSize(byId('$modelId.8')).height,
        );
      });

      testWidgets('setas mantêm a opção destacada visível em lista mista', (
        tester,
      ) async {
        answerModels([
          for (var i = 0; i < 15; i++)
            Model(
              idModel: 100 + i,
              model: 'stk$i',
              inSelectedType: i.isEven,
              typeNames: i.isEven ? const [] : ['aspirador'],
            ),
        ]);
        await pumpForm(tester, withBrand());
        await type(tester, modelId, 'stk');
        final viewport = tester.getRect(
          find
              .ancestor(
                of: byId('$modelId.100'),
                matching: find.byType(SingleChildScrollView),
              )
              .first,
        );

        Future<void> expectVisible(LogicalKeyboardKey key, int index) async {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
          final id = index == 15 ? 'create' : '${100 + index}';
          final option = tester.getRect(byId('$modelId.$id'));
          expect(
            option.top,
            greaterThanOrEqualTo(viewport.top - 0.01),
            reason: id,
          );
          expect(
            option.bottom,
            lessThanOrEqualTo(viewport.bottom + 0.01),
            reason: id,
          );
        }

        for (var i = 0; i <= 15; i++) {
          await expectVisible(LogicalKeyboardKey.arrowDown, i);
        }
        await expectVisible(LogicalKeyboardKey.arrowDown, 0);
        await expectVisible(LogicalKeyboardKey.arrowUp, 15);
        for (var i = 14; i >= 0; i--) {
          await expectVisible(LogicalKeyboardKey.arrowUp, i);
        }
      });
    });

    group('"Sem marca" e "Sem modelo"', () {
      const noBrand = 'newOrder.noBrand';
      const noModel = 'newOrder.noModel';

      bool isEnabled(WidgetTester tester, String id) => tester
          .widget<ButtonStyleButton>(
            find.descendant(
              of: byId(id),
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          )
          .enabled;

      testWidgets('gravam os valores exatos, sem checagem nem mensagem', (
        tester,
      ) async {
        await pumpForm(tester, withType());

        await tester.tap(byId(noBrand));
        await tester.pumpAndSettle();
        expect(created, ['brand:sem marca']);
        expect(textOf(tester, brandId), 'Sem Marca');
        expect(textOf(tester, modelId), isEmpty);

        await tester.tap(byId(noModel));
        await tester.pumpAndSettle();
        expect(created, ['brand:sem marca', 'model:s/modelo']);
        expect(textOf(tester, modelId), 'S/modelo');

        expect(checks, isEmpty);
        expect(find.byType(SnackBar), findsNothing);
        await tapConfirm(tester);
        expect(confirmed.single.brandId, 91);
        expect(confirmed.single.brand, 'sem marca');
        expect(confirmed.single.modelId, 92);
        expect(confirmed.single.model, 's/modelo');
      });

      testWidgets('só habilitam quando há o que preencher', (tester) async {
        await pumpForm(tester, NewDeviceDraft());
        // Marca é independente de tipo: "Sem marca" já está disponível.
        expect(isEnabled(tester, noBrand), isTrue);
        expect(isEnabled(tester, noModel), isFalse);

        await tester.tap(byId(noBrand));
        await tester.pumpAndSettle();
        expect(isEnabled(tester, noBrand), isFalse);
        expect(isEnabled(tester, noModel), isTrue);

        await tester.tap(byId(noModel));
        await tester.pumpAndSettle();
        expect(isEnabled(tester, noModel), isFalse);

        await tester.tap(byId('$brandId.clear'));
        await tester.pumpAndSettle();
        expect(isEnabled(tester, noBrand), isTrue);
        expect(isEnabled(tester, noModel), isFalse);
      });

      testWidgets('falha mostra o erro e mantém o campo', (tester) async {
        catalog.onCreateBrand = (_) async => const Err(NetworkFailure());
        await pumpForm(tester, withType());
        await type(tester, brandId, 'phi');

        tester
            .widget<ButtonStyleButton>(
              find.descendant(
                of: byId(noBrand),
                matching: find.bySubtype<ButtonStyleButton>(),
              ),
            )
            .onPressed!();
        await tester.pumpAndSettle();

        expect(find.textContaining('Erro ao criar'), findsOneWidget);
        expect(textOf(tester, brandId), 'phi');
        expect(isSelected(tester, brandId), isFalse);
        expect(isEnabled(tester, noBrand), isTrue);
        await dismissMessage(tester);
      });

      testWidgets('toque duplo cria uma vez; resposta tardia é descartada', (
        tester,
      ) async {
        final creation = Completer<void>();
        beforeCreate = () => creation.future;
        await pumpForm(tester, withType());

        await tester.tap(byId(noBrand));
        await tester.tap(byId(noBrand));
        await tester.pump();
        await tester.tap(byId(noBrand));
        expect(created, ['brand:sem marca']);

        await tester.tap(byId('$typeId.clear'));
        await tester.pumpAndSettle();
        creation.complete();
        await tester.pumpAndSettle();

        // Tipo não é pré-requisito de marca: a marca selecionada permanece.
        expect(textOf(tester, brandId), 'Sem Marca');
        expect(isSelected(tester, brandId), isTrue);
      });
    });

    for (final scale in [1.0, 1.3]) {
      testWidgets('cabe em 390 px com fonte em ${scale}x', (tester) async {
        await pumpForm(
          tester,
          withType(),
          surfaceSize: const Size(390, 844),
          textScaler: TextScaler.linear(scale),
        );

        expect(tester.takeException(), isNull);
        for (final id in [
          'newOrder.cancelNewDevice',
          'newOrder.confirmNewDevice',
          'newOrder.noBrand',
          'newOrder.noModel',
        ]) {
          final rect = tester.getRect(byId(id));
          expect(rect.left, greaterThanOrEqualTo(0), reason: id);
          expect(rect.right, lessThanOrEqualTo(390), reason: id);
        }
      });
    }
  });

  group('tensão e independência tipo/marca/modelo', () {
    Finder byId(String id) => find.bySemanticsIdentifier(id);

    String textOf(WidgetTester tester, String id) => tester
        .widget<EditableText>(
          find.descendant(of: byId(id), matching: find.byType(EditableText)),
        )
        .controller
        .text;

    bool isReadOnly(WidgetTester tester, String id) => tester
        .widget<EditableText>(
          find.descendant(of: byId(id), matching: find.byType(EditableText)),
        )
        .readOnly;

    NewDeviceDraft completeDraft() => NewDeviceDraft(
      typeId: 1,
      type: 'Lavadora',
      brandId: 2,
      brand: 'LG',
      modelId: 3,
      model: 'Lavadora Turbo',
      colors: ['Branco'],
    );

    for (final (name, size) in [
      ('mobile', const Size(390, 844)),
      ('desktop', const Size(1280, 900)),
    ]) {
      testWidgets('campo Tensão aparece e é enviado no $name', (tester) async {
        final confirmed = <NewDeviceDraft>[];
        await pumpSection(
          tester,
          draft: completeDraft(),
          onConfirm: confirmed.add,
          surfaceSize: size,
        );
        await tester.pumpAndSettle();

        final voltage = byId('newOrder.newDeviceVoltage');
        expect(voltage, findsOneWidget);
        expect(find.text('Tensão'), findsOneWidget);
        expect(find.text('Não informado'), findsOneWidget);

        await tester.ensureVisible(voltage);
        await tester.pumpAndSettle();
        await tester.tap(voltage);
        await tester.pumpAndSettle();
        await tester.tap(
          byId('newOrder.newDeviceVoltage.v127'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        await tapConfirm(tester);
        expect(confirmed.single.voltage, DeviceVoltage.v127);
      });
    }

    testWidgets('rascunho com tensão carrega o valor selecionado', (
      tester,
    ) async {
      await pumpSection(
        tester,
        draft: NewDeviceDraft(
          typeId: 1,
          type: 'Lavadora',
          brandId: 2,
          brand: 'LG',
          modelId: 3,
          model: 'Lavadora Turbo',
          colors: ['Branco'],
          voltage: DeviceVoltage.bivolt,
        ),
        onConfirm: (_) {},
      );
      await tester.pumpAndSettle();

      expect(find.text('Bivolt'), findsOneWidget);
    });

    testWidgets(
      'marca funciona sem tipo e modelo busca sem typeId quando tipo vazio',
      (tester) async {
        final brandQueries = <String?>[];
        final modelCalls = <(int?, int, String?)>[];
        final confirmed = <NewDeviceDraft>[];
        final catalog = FakeCatalogRepository()
          ..onSearchTypes =
              (query, {page = 0, size = 15, forceRefresh = false}) async {
                return Ok(makePage([Type(idType: 1, type: 'Lavadora')]));
              }
          ..onSearchBrands =
              (query, {page = 0, size = 15, forceRefresh = false}) async {
                brandQueries.add(query);
                return Ok(makePage([Brand(idBrand: 2, brand: 'LG')]));
              }
          ..onSearchModels =
              (
                typeId,
                brandId,
                query, {
                page = 0,
                size = 15,
                forceRefresh = false,
              }) async {
                modelCalls.add((typeId, brandId, query));
                return Ok(
                  makePage([
                    Model(
                      idModel: 3,
                      model: 'Lavadora Turbo',
                      inSelectedType: false,
                      typeNames: ['Lavadora'],
                    ),
                  ]),
                );
              };

        await pumpSection(
          tester,
          draft: NewDeviceDraft(colors: ['Branco']),
          onConfirm: confirmed.add,
          catalog: catalog,
        );
        await tester.pumpAndSettle();

        // Sem tipo selecionado, a marca continua habilitada e busca normal.
        await tester.enterText(byId('newOrder.newDeviceBrand'), 'LG');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(brandQueries, ['LG']);
        await tester.tap(byId('newOrder.newDeviceBrand.2'));
        await tester.pumpAndSettle();
        expect(textOf(tester, 'newOrder.newDeviceBrand'), 'LG');

        // Modelo depende só da marca; sem tipo envia sem typeId e sem "Usado em".
        await tester.enterText(byId('newOrder.newDeviceModel'), 'Lava');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(modelCalls, [(null, 2, 'Lava')]);
        expect(find.textContaining('Usado em'), findsNothing);

        await tester.tap(byId('newOrder.newDeviceModel.3'));
        await tester.pumpAndSettle();
        expect(textOf(tester, 'newOrder.newDeviceModel'), 'Lavadora Turbo');

        // Tipo continua obrigatório para salvar.
        await tapConfirm(tester);
        expect(confirmed, isEmpty);
        expect(find.text('Selecione um tipo de aparelho'), findsOneWidget);
      },
    );

    testWidgets('busca de modelo com tipo selecionado envia o typeId', (
      tester,
    ) async {
      final modelCalls = <(int?, int, String?)>[];
      final catalog = FakeCatalogRepository()
        ..onSearchTypes =
            (query, {page = 0, size = 15, forceRefresh = false}) async {
              return Ok(makePage([Type(idType: 1, type: 'Lavadora')]));
            }
        ..onSearchBrands =
            (query, {page = 0, size = 15, forceRefresh = false}) async {
              return Ok(makePage([Brand(idBrand: 2, brand: 'LG')]));
            }
        ..onSearchModels =
            (
              typeId,
              brandId,
              query, {
              page = 0,
              size = 15,
              forceRefresh = false,
            }) async {
              modelCalls.add((typeId, brandId, query));
              return Ok(
                makePage([
                  Model(
                    idModel: 3,
                    model: 'Lavadora Turbo',
                    inSelectedType: false,
                    typeNames: ['Lavadora'],
                  ),
                ]),
              );
            };

      await pumpSection(
        tester,
        draft: NewDeviceDraft(
          typeId: 1,
          type: 'Lavadora',
          brandId: 2,
          brand: 'LG',
          colors: ['Branco'],
        ),
        onConfirm: (_) {},
        catalog: catalog,
      );
      await tester.pumpAndSettle();

      await tester.enterText(byId('newOrder.newDeviceModel'), 'Lava');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(modelCalls, [(1, 2, 'Lava')]);
      expect(find.text('Usado em Lavadora'), findsOneWidget);
    });

    testWidgets('alterar/limpar tipo preserva marca e modelo selecionados', (
      tester,
    ) async {
      final confirmed = <NewDeviceDraft>[];
      final catalog = FakeCatalogRepository()
        ..onSearchTypes =
            (query, {page = 0, size = 15, forceRefresh = false}) async =>
                Ok(makePage([Type(idType: 7, type: 'Geladeira')]));

      await pumpSection(
        tester,
        draft: completeDraft(),
        onConfirm: confirmed.add,
        catalog: catalog,
      );
      await tester.pumpAndSettle();

      await tester.tap(byId('newOrder.newDeviceType.clear'));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'newOrder.newDeviceBrand'), 'LG');
      expect(isReadOnly(tester, 'newOrder.newDeviceBrand'), isTrue);
      expect(textOf(tester, 'newOrder.newDeviceModel'), 'Lavadora Turbo');
      expect(isReadOnly(tester, 'newOrder.newDeviceModel'), isTrue);

      await tester.enterText(byId('newOrder.newDeviceType'), 'Geladeira');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(byId('newOrder.newDeviceType.7'));
      await tester.pumpAndSettle();

      expect(textOf(tester, 'newOrder.newDeviceBrand'), 'LG');
      expect(textOf(tester, 'newOrder.newDeviceModel'), 'Lavadora Turbo');

      await tapConfirm(tester);
      expect(confirmed.single.typeId, 7);
      expect(confirmed.single.brandId, 2);
      expect(confirmed.single.modelId, 3);
    });

    testWidgets('alterar/limpar marca limpa o modelo selecionado', (
      tester,
    ) async {
      await pumpSection(tester, draft: completeDraft(), onConfirm: (_) {});
      await tester.pumpAndSettle();

      await tester.tap(byId('newOrder.newDeviceBrand.clear'));
      await tester.pumpAndSettle();

      expect(textOf(tester, 'newOrder.newDeviceBrand'), isEmpty);
      expect(textOf(tester, 'newOrder.newDeviceModel'), isEmpty);
      expect(byId('newOrder.newDeviceModel.clear'), findsNothing);
      expect(byId('newOrder.newDeviceModel').evaluate().length, 1);
      final modelField = tester.widget<TextFormField>(
        find.descendant(
          of: byId('newOrder.newDeviceModel'),
          matching: find.byType(TextFormField),
        ),
      );
      expect(modelField.enabled, isFalse);
    });

    testWidgets('360 px com fonte 2.0 sem overflow no formulário e no helper', (
      tester,
    ) async {
      final catalog = FakeCatalogRepository()
        ..onSearchBrands =
            (query, {page = 0, size = 15, forceRefresh = false}) async =>
                Ok(makePage([Brand(idBrand: 2, brand: 'Electrolux')]));

      await pumpSection(
        tester,
        draft: NewDeviceDraft(colors: ['Branco']),
        onConfirm: (_) {},
        catalog: catalog,
        surfaceSize: const Size(360, 640),
        textScaler: const TextScaler.linear(2.0),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(byId('newOrder.newDeviceVoltage'), findsOneWidget);

      await tester.enterText(byId('newOrder.newDeviceBrand'), 'Eletro');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Texto digitado é consulta'), findsOneWidget);
      expect(byId('newOrder.newDeviceBrand.2'), findsOneWidget);
    });
  });
}
