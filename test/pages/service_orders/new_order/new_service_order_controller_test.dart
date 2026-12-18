import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_controller.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_customer_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../support/fixtures/customer_fixture.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/fixtures/whatsapp_session_fixture.dart';

void main() {
  group('NewServiceOrderController', () {
    test(
      'lookup pre-selects matched device and submits with Idempotency-Key',
      () async {
        String? capturedKey;
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
        orderRepo.onOpen = (input, key) async {
          capturedKey = key;
          return Ok(
            buildServiceOrder(
              id: 2001,
              revision: input.revision,
              warnings: const ['warranty.expired'],
            ),
          );
        };

        final deviceRepo = FakeCustomerDeviceRepository();
        deviceRepo.onLookupCustomers = (_, _, _) async => Ok(
          buildPage([
            buildCustomerLookupItem(
              customerId: 10,
              matchedBy: CustomerLookupMatch.device,
              matchedCustomerDeviceId: 501,
            ),
          ]),
        );
        deviceRepo.onListByCustomer = (_) async =>
            Ok([buildCustomerDeviceSummary(id: 501)]);

        final controller = NewServiceOrderController(
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: deviceRepo,
          catalogRepository: FakeCatalogRepository(),
          whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
          customerRepository: FakeCustomerRepository(),
          idempotencyKeyGenerator: () => 'fixed-idem-key',
        );
        addTearDown(controller.dispose);

        final messages = <UiMessage>[];
        final sub = controller.messages.listen(messages.add);
        addTearDown(sub.cancel);

        await controller.lookup('AP-501');
        expect(controller.lookupResults.length, 1);

        await controller.selectCustomer(controller.lookupResults.first);
        expect(controller.selectedDevice?.id, 501);

        final created = await controller.submitForExistingDevice(
          customerDeviceId: 501,
          problem: 'Voltou sem imagem',
          revision: true,
        );

        expect(created?.id, 2001);
        expect(capturedKey, 'fixed-idem-key');
        expect(messages.single.text, contains('garantia de origem vencida'));
      },
    );

    test(
      'loadCustomer selects the customer from the record and loads its devices',
      () async {
        final orderRepo = FakeServiceOrderRepository()
          ..onSearchAccessories = (_, _) async =>
              const Ok(AccessoriesResult(results: [], suggestions: []));
        final deviceRepo = FakeCustomerDeviceRepository()
          ..onListByCustomer = (customerId) async =>
              Ok([buildCustomerDeviceSummary(id: 501, customerId: customerId)]);
        final customerRepo = FakeCustomerRepository()
          ..onGetCustomer = (customerId) async => Ok(
            makeCustomerModel(
              customerId: customerId,
              name: 'Maria Silva',
              phones: [
                PhoneModel(idCellphone: 1, number: '1133334444', main: false),
                PhoneModel(
                  idCellphone: 2,
                  number: '11999990000',
                  main: true,
                  name: 'WhatsApp',
                ),
              ],
            ),
          );

        final controller = NewServiceOrderController(
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: deviceRepo,
          catalogRepository: FakeCatalogRepository(),
          whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
          customerRepository: customerRepo,
        );
        addTearDown(controller.dispose);

        final item = await controller.loadCustomer(10);

        expect(item?.customerId, 10);
        expect(controller.selectedCustomer?.name, 'Maria Silva');
        expect(controller.selectedCustomer?.primaryPhone, '11999990000');
        expect(
          controller.selectedCustomer?.matchedBy,
          CustomerLookupMatch.customer,
        );
        expect(controller.customerDevices, hasLength(1));
        expect(controller.customerDevices.single.customerId, 10);
        expect(controller.currentStep, 1);
        expect(customerRepo.requestedCustomerIds, [10]);
      },
    );

    test(
      'loadCustomer failure stays on step 1 and warns without loading devices',
      () async {
        final orderRepo = FakeServiceOrderRepository()
          ..onSearchAccessories = (_, _) async =>
              const Ok(AccessoriesResult(results: [], suggestions: []));
        final deviceRepo = FakeCustomerDeviceRepository();
        final customerRepo = FakeCustomerRepository()
          ..onGetCustomer = (_) async => const Err(NetworkFailure());

        final controller = NewServiceOrderController(
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: deviceRepo,
          catalogRepository: FakeCatalogRepository(),
          whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
          customerRepository: customerRepo,
        );
        addTearDown(controller.dispose);

        final messages = <UiMessage>[];
        final sub = controller.messages.listen(messages.add);
        addTearDown(sub.cancel);

        final item = await controller.loadCustomer(99);

        expect(item, isNull);
        expect(controller.selectedCustomer, isNull);
        expect(controller.customerDevices, isEmpty);
        expect(controller.currentStep, 0);
        expect(
          messages.single.text,
          'Não foi possível carregar o cliente. Selecione-o para continuar.',
        );
      },
    );
    test('createQuickCustomer sends and keeps the customer notes', () async {
      final orderRepo = FakeServiceOrderRepository();
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onListByCustomer = (_) async => const Ok([]);
      final customerRepo = FakeCustomerRepository()
        ..onCreateCustomer = (input) async =>
            Ok(makeCustomerModel(name: input.name ?? '', notes: input.notes));

      final controller = NewServiceOrderController(
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: deviceRepo,
        catalogRepository: FakeCatalogRepository(),
        whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
        customerRepository: customerRepo,
      );
      addTearDown(controller.dispose);

      final created = await controller.createQuickCustomer(
        name: 'Maria Silva',
        phone: '11999990000',
        cpf: '52998224725',
        gender: 'Feminino',
        notes: 'Só retira à tarde',
      );

      final sent = customerRepo.createdCustomers.single;
      expect(sent.cpf, '52998224725');
      expect(sent.gender, 'Feminino');
      expect(sent.toJson()['gender'], 'Feminino');
      expect(sent.notes, 'Só retira à tarde');
      expect(created?.notes, 'Só retira à tarde');
      expect(controller.selectedCustomer?.notes, 'Só retira à tarde');
    });

    test('createQuickCustomer para CNPJ não envia gender', () async {
      final customerRepo = FakeCustomerRepository()
        ..onCreateCustomer = (input) async =>
            Ok(makeCustomerModel(name: input.name ?? ''));

      final controller = NewServiceOrderController(
        serviceOrderRepository: FakeServiceOrderRepository(),
        customerDeviceRepository: FakeCustomerDeviceRepository()
          ..onListByCustomer = (_) async => const Ok([]),
        catalogRepository: FakeCatalogRepository(),
        whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
        customerRepository: customerRepo,
      );
      addTearDown(controller.dispose);

      await controller.createQuickCustomer(
        name: 'Oficina Almeida LTDA',
        phone: '1133334444',
        cpf: '11222333000181',
      );

      final sent = customerRepo.createdCustomers.single;
      expect(sent.cpf, '11222333000181');
      expect(sent.gender, isNull);
      expect(sent.toJson().containsKey('gender'), isFalse);
    });
  });

  group('NewServiceOrderController — confirmação automática (WORKS-16)', () {
    NotificationTemplate template({required bool enabled}) =>
        NotificationTemplate(
          key: NotificationTemplateKey.serviceOrderCreated.apiValue,
          body: 'Olá {cliente}',
          enabled: enabled,
        );

    ({
      NewServiceOrderController controller,
      FakeServiceOrderRepository orderRepo,
      FakeCustomerRepository customerRepo,
      List<CreateServiceOrderInput> sent,
    })
    build({
      Result<NotificationTemplate>? templateResult,
      Result<WhatsAppSession>? whatsAppSessionResult,
    }) {
      final sent = <CreateServiceOrderInput>[];
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onSearchAccessories = (_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onOpen = (input, _) async {
        sent.add(input);
        return Ok(buildServiceOrder(id: 3001));
      };
      if (templateResult != null) {
        orderRepo.onGetNotificationTemplate = (_) async => templateResult;
      }
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onListByCustomer = (_) async =>
            Ok([buildCustomerDeviceSummary(id: 501)]);
      final customerRepo = FakeCustomerRepository(
        getCustomerResult: Ok(
          makeCustomerModel(
            customerId: 10,
            phones: [
              PhoneModel(idCellphone: 1, number: '11999990000', main: true),
              PhoneModel(
                idCellphone: 2,
                number: '11988887777',
                main: false,
                name: 'Esposa',
              ),
            ],
          ),
        ),
      );
      final controller = NewServiceOrderController(
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: deviceRepo,
        catalogRepository: FakeCatalogRepository(),
        whatsAppSessionRepository: FakeWhatsAppSessionRepository(
          statusResult: whatsAppSessionResult,
        ),
        customerRepository: customerRepo,
        idempotencyKeyGenerator: () => 'k',
      );
      addTearDown(controller.dispose);
      return (
        controller: controller,
        orderRepo: orderRepo,
        customerRepo: customerRepo,
        sent: sent,
      );
    }

    test(
      'template habilitado: checkbox marcado, telefones com apelido e envio dos campos',
      () async {
        final ctx = build(templateResult: Ok(template(enabled: true)));
        await ctx.controller.loadNotificationSettings();
        await ctx.controller.selectCustomer(buildCustomerLookupItem());
        await pumpEventQueue();

        expect(ctx.controller.canNotifyOnCreate, isTrue);
        expect(ctx.controller.notifyBlockedReasons, isEmpty);
        expect(ctx.controller.notifyCustomer, isTrue);
        expect(ctx.controller.notifyPhones.map((p) => p.alias), [
          'Telefone principal',
          'Esposa',
        ]);

        ctx.controller.setNotifyPhone(2);
        await ctx.controller.submitForExistingDevice(
          customerDeviceId: 501,
          problem: 'Não liga',
        );

        expect(ctx.sent.single.notifyCustomer, isTrue);
        expect(ctx.sent.single.notifyPhoneId, 2);
      },
    );

    test('settingsLoading: sem avisos de bloqueio enquanto carrega', () async {
      final gate = Completer<void>();
      final ctx = build(templateResult: Ok(template(enabled: false)));
      ctx.orderRepo.onGetNotificationTemplate = (_) async {
        await gate.future;
        return Ok(template(enabled: false));
      };

      final load = ctx.controller.loadNotificationSettings();
      expect(ctx.controller.settingsLoading, isTrue);
      expect(ctx.controller.notifyBlockedReasons, isEmpty);

      gate.complete();
      await load;

      expect(ctx.controller.settingsLoading, isFalse);
      expect(ctx.controller.notifyBlockedReasons, isNotEmpty);
    });

    test('sem telefone principal envia o telefone pré-selecionado', () async {
      final ctx = build(templateResult: Ok(template(enabled: true)));
      ctx.customerRepo.getCustomerResult = Ok(
        makeCustomerModel(
          customerId: 10,
          phones: [
            PhoneModel(idCellphone: 7, number: '11977776666', main: false),
          ],
        ),
      );
      await ctx.controller.loadNotificationSettings();
      await ctx.controller.selectCustomer(buildCustomerLookupItem());
      await pumpEventQueue();

      await ctx.controller.submitForExistingDevice(
        customerDeviceId: 501,
        problem: 'Não liga',
      );

      expect(ctx.sent.single.notifyPhoneId, 7);
    });

    test('usuário desmarca: envia notifyCustomer=false sem telefone', () async {
      final ctx = build(templateResult: Ok(template(enabled: true)));
      await ctx.controller.loadNotificationSettings();
      await ctx.controller.selectCustomer(buildCustomerLookupItem());
      ctx.controller
        ..setNotifyPhone(2)
        ..setNotifyCustomer(false);

      await ctx.controller.submitForExistingDevice(
        customerDeviceId: 501,
        problem: 'Não liga',
      );

      expect(ctx.sent.single.notifyCustomer, isFalse);
      expect(ctx.sent.single.notifyPhoneId, isNull);
    });

    test('template desabilitado: não oferece nem envia os campos', () async {
      final ctx = build(templateResult: Ok(template(enabled: false)));
      await ctx.controller.loadNotificationSettings();
      await ctx.controller.selectCustomer(buildCustomerLookupItem());

      await ctx.controller.submitForExistingDevice(
        customerDeviceId: 501,
        problem: 'Não liga',
      );

      expect(ctx.controller.canNotifyOnCreate, isFalse);
      expect(ctx.controller.notifyBlockedReasons, [
        'Envio automático desabilitado. Ative em Configurações → Mensagens.',
      ]);
      expect(ctx.customerRepo.getCalls, 0);
      expect(ctx.sent.single.notifyCustomer, isNull);
      expect(ctx.sent.single.toJson().containsKey('notifyCustomer'), isFalse);
    });

    test(
      'WhatsApp desconectado: bloqueia o envio mesmo com template habilitado',
      () async {
        final ctx = build(
          templateResult: Ok(template(enabled: true)),
          whatsAppSessionResult: Ok(buildWhatsAppSession(connected: false)),
        );
        await ctx.controller.loadNotificationSettings();
        await ctx.controller.selectCustomer(buildCustomerLookupItem());

        expect(ctx.controller.canNotifyOnCreate, isFalse);
        expect(ctx.controller.notifyCustomer, isFalse);
        expect(ctx.controller.notifyBlockedReasons, [
          'A sessão do WhatsApp caiu. Reconecte em Configurações → Mensagens.',
        ]);
        expect(ctx.customerRepo.getCalls, 0);

        // Nem a seleção manual reabilita o envio bloqueado.
        ctx.controller.setNotifyCustomer(true);
        expect(ctx.controller.notifyCustomer, isFalse);

        await ctx.controller.submitForExistingDevice(
          customerDeviceId: 501,
          problem: 'Não liga',
        );

        expect(ctx.sent.single.notifyCustomer, isNull);
        expect(ctx.sent.single.notifyPhoneId, isNull);
      },
    );

    test(
      'template desabilitado e WhatsApp desconectado: dois avisos',
      () async {
        final ctx = build(
          templateResult: Ok(template(enabled: false)),
          whatsAppSessionResult: Ok(buildWhatsAppSession(connected: false)),
        );
        await ctx.controller.loadNotificationSettings();

        expect(ctx.controller.canNotifyOnCreate, isFalse);
        expect(ctx.controller.notifyBlockedReasons, [
          'Envio automático desabilitado. Ative em Configurações → Mensagens.',
          'A sessão do WhatsApp caiu. Reconecte em Configurações → Mensagens.',
        ]);
      },
    );

    test(
      'falha ao consultar o template não bloqueia a criação da OS',
      () async {
        final ctx = build(templateResult: const Err(NetworkFailure()));
        await ctx.controller.loadNotificationSettings();
        await ctx.controller.selectCustomer(buildCustomerLookupItem());

        final created = await ctx.controller.submitForExistingDevice(
          customerDeviceId: 501,
          problem: 'Não liga',
        );

        expect(created?.id, 3001);
        expect(ctx.controller.canNotifyOnCreate, isFalse);
        expect(ctx.sent.single.notifyCustomer, isNull);
      },
    );
  });

  group('troca de cliente com cargas concorrentes', () {
    NewServiceOrderController buildController({
      required FakeCustomerDeviceRepository deviceRepo,
      FakeCustomerRepository? customerRepo,
    }) {
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onSearchAccessories = (_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: []));
      final controller = NewServiceOrderController(
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: deviceRepo,
        catalogRepository: FakeCatalogRepository(),
        whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
        customerRepository: customerRepo ?? FakeCustomerRepository(),
      );
      addTearDown(controller.dispose);
      return controller;
    }

    /// Cliente 10 (A) responde só quando [slowA] é completado; os demais
    /// (cliente 20 = B) respondem na hora com o aparelho 601.
    FakeCustomerDeviceRepository devicesWithSlowA(
      Completer<Result<List<CustomerDeviceSummary>>> slowA,
    ) {
      return FakeCustomerDeviceRepository()
        ..onListByCustomer = (customerId) async {
          if (customerId == 10) return slowA.future;
          return Ok([
            buildCustomerDeviceSummary(id: 601, customerId: customerId),
          ]);
        };
    }

    test(
      'A lento e B rápido: B mostra os próprios aparelhos antes de A responder',
      () async {
        final slowA = Completer<Result<List<CustomerDeviceSummary>>>();
        final controller = buildController(deviceRepo: devicesWithSlowA(slowA));

        final pendingA = controller.selectCustomer(
          buildCustomerLookupItem(customerId: 10, matchedCustomerDeviceId: 501),
        );
        final appliedB = await controller.selectCustomer(
          buildCustomerLookupItem(
            customerId: 20,
            name: 'Bruno Lima',
            matchedCustomerDeviceId: 601,
          ),
        );

        expect(appliedB, isTrue);
        expect(controller.selectedCustomer?.customerId, 20);
        expect(controller.customerDevices.map((d) => d.id), [601]);
        expect(controller.selectedDevice?.id, 601);

        slowA.complete(
          Ok([buildCustomerDeviceSummary(id: 501, customerId: 10)]),
        );
        await pendingA;
      },
    );

    test(
      'A responde depois de B: a resposta antiga não troca aparelhos nem destaque',
      () async {
        final slowA = Completer<Result<List<CustomerDeviceSummary>>>();
        final controller = buildController(deviceRepo: devicesWithSlowA(slowA));

        final pendingA = controller.selectCustomer(
          buildCustomerLookupItem(customerId: 10, matchedCustomerDeviceId: 501),
        );
        await controller.selectCustomer(
          buildCustomerLookupItem(
            customerId: 20,
            name: 'Bruno Lima',
            matchedCustomerDeviceId: 601,
          ),
        );

        slowA.complete(
          Ok([
            buildCustomerDeviceSummary(id: 501, customerId: 10),
            buildCustomerDeviceSummary(id: 502, customerId: 10),
          ]),
        );

        expect(await pendingA, isFalse);
        expect(controller.selectedCustomer?.customerId, 20);
        expect(controller.customerDevices.map((d) => d.id), [601]);
        expect(controller.selectedDevice?.id, 601);
      },
    );

    test(
      'A falha depois de B carregar: sem aviso de erro e B continua com os seus aparelhos',
      () async {
        final slowA = Completer<Result<List<CustomerDeviceSummary>>>();
        final controller = buildController(deviceRepo: devicesWithSlowA(slowA));
        final messages = <UiMessage>[];
        final sub = controller.messages.listen(messages.add);
        addTearDown(sub.cancel);

        final pendingA = controller.selectCustomer(
          buildCustomerLookupItem(customerId: 10),
        );
        await controller.selectCustomer(
          buildCustomerLookupItem(customerId: 20, name: 'Bruno Lima'),
        );

        slowA.complete(const Err(NetworkFailure()));

        expect(await pendingA, isFalse);
        await pumpEventQueue();
        expect(messages, isEmpty);
        expect(controller.selectedCustomer?.customerId, 20);
        expect(controller.customerDevices.map((d) => d.id), [601]);
      },
    );

    test(
      'mesmo cliente escolhido duas vezes: a segunda escolha carrega de novo e a última vale',
      () async {
        final firstLoad = Completer<Result<List<CustomerDeviceSummary>>>();
        var loads = 0;
        final deviceRepo = FakeCustomerDeviceRepository()
          ..onListByCustomer = (customerId) async {
            loads++;
            if (loads == 1) return firstLoad.future;
            return Ok([
              buildCustomerDeviceSummary(id: 502, customerId: customerId),
            ]);
          };
        final controller = buildController(deviceRepo: deviceRepo);

        final firstPick = controller.selectCustomer(
          buildCustomerLookupItem(customerId: 10, matchedCustomerDeviceId: 502),
        );
        final secondApplied = await controller.selectCustomer(
          buildCustomerLookupItem(customerId: 10),
        );

        expect(secondApplied, isTrue);
        expect(loads, 2);
        expect(controller.customerDevices.map((d) => d.id), [502]);
        expect(controller.selectedDevice, isNull);

        firstLoad.complete(Ok([buildCustomerDeviceSummary(id: 502)]));
        expect(await firstPick, isFalse);
        expect(controller.customerDevices.map((d) => d.id), [502]);
        expect(controller.selectedDevice, isNull);
      },
    );

    test(
      'trocar de cliente esvazia os aparelhos do anterior enquanto a nova carga não chega',
      () async {
        final slowB = Completer<Result<List<CustomerDeviceSummary>>>();
        final deviceRepo = FakeCustomerDeviceRepository()
          ..onListByCustomer = (customerId) async {
            if (customerId == 20) return slowB.future;
            return Ok([
              buildCustomerDeviceSummary(id: 501, customerId: customerId),
            ]);
          };
        final controller = buildController(deviceRepo: deviceRepo);

        await controller.selectCustomer(
          buildCustomerLookupItem(customerId: 10),
        );
        expect(controller.customerDevices.map((d) => d.id), [501]);

        final pendingB = controller.selectCustomer(
          buildCustomerLookupItem(customerId: 20, name: 'Bruno Lima'),
        );
        expect(controller.selectedCustomer?.customerId, 20);
        expect(controller.customerDevices, isEmpty);

        slowB.complete(
          Ok([buildCustomerDeviceSummary(id: 601, customerId: 20)]),
        );
        expect(await pendingB, isTrue);
        expect(controller.customerDevices.map((d) => d.id), [601]);
      },
    );

    test(
      'carga da rota superada por uma escolha do usuário não seleciona o cliente da rota',
      () async {
        final routeLoad = Completer<Result<CustomerModel>>();
        final customerRepo = FakeCustomerRepository()
          ..onGetCustomer = (customerId) async {
            if (customerId == 10) return routeLoad.future;
            return Ok(
              makeCustomerModel(customerId: customerId, name: 'Bruno Lima'),
            );
          };
        final deviceRepo = FakeCustomerDeviceRepository()
          ..onListByCustomer = (customerId) async =>
              Ok([buildCustomerDeviceSummary(id: 601, customerId: customerId)]);
        final controller = buildController(
          deviceRepo: deviceRepo,
          customerRepo: customerRepo,
        );

        final pendingRoute = controller.loadCustomer(10);
        await controller.selectCustomer(
          buildCustomerLookupItem(customerId: 20, name: 'Bruno Lima'),
        );
        routeLoad.complete(
          Ok(makeCustomerModel(customerId: 10, name: 'Maria Silva')),
        );

        expect(await pendingRoute, isNull);
        expect(controller.selectedCustomer?.customerId, 20);
        expect(controller.customerDevices.map((d) => d.id), [601]);
      },
    );

    test(
      'cadastro rápido lento não substitui o cliente escolhido depois',
      () async {
        final creation = Completer<Result<CustomerModel>>();
        final customerRepo = FakeCustomerRepository()
          ..onCreateCustomer = ((_) => creation.future);
        final deviceRepo = FakeCustomerDeviceRepository()
          ..onListByCustomer = (customerId) async =>
              Ok([buildCustomerDeviceSummary(id: 601, customerId: customerId)]);
        final controller = buildController(
          deviceRepo: deviceRepo,
          customerRepo: customerRepo,
        );

        final pendingCreation = controller.createQuickCustomer(
          name: 'Maria Silva',
          phone: '11999990000',
          cpf: '52998224725',
          gender: 'Feminino',
        );
        await controller.selectCustomer(
          buildCustomerLookupItem(customerId: 20, name: 'Bruno Lima'),
        );
        creation.complete(Ok(makeCustomerModel(customerId: 99)));

        expect((await pendingCreation)?.customerId, 99);
        expect(controller.selectedCustomer?.customerId, 20);
        expect(controller.customerDevices.map((d) => d.id), [601]);
      },
    );
  });

  group('salvamento e tensão (WORKS-164)', () {
    NewServiceOrderController buildController(
      FakeServiceOrderRepository orderRepo,
    ) {
      final controller = NewServiceOrderController(
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: FakeCustomerDeviceRepository(),
        catalogRepository: FakeCatalogRepository(),
        whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
        customerRepository: FakeCustomerRepository(),
      );
      addTearDown(controller.dispose);
      return controller;
    }

    CreateServiceOrderInput newDeviceInput(DeviceVoltage? voltage) =>
        CreateServiceOrderInput(
          newDevice: NewDeviceForOrderInput(
            customerId: 15,
            typeBrandModel: TypeBrandModelInput(
              type: 'aspirador vertical',
              brand: 'electrolux',
              model: 'erg22',
            ),
            colors: const ['preto'],
            voltage: voltage,
          ),
          problem: 'Não liga',
        );

    test(
      'submitForNewDevice envia a tensão selecionada no newDevice',
      () async {
        CreateServiceOrderInput? captured;
        final repo = FakeServiceOrderRepository()
          ..onOpen = (input, _) async {
            captured = input;
            return Ok(buildServiceOrder(id: 3001));
          };
        final controller = buildController(repo);

        final created = await controller.submitForNewDevice(
          customerId: 15,
          typeBrandModel: TypeBrandModelInput(
            type: 'aspirador vertical',
            brand: 'electrolux',
            model: 'erg22',
          ),
          colors: const ['preto'],
          voltage: DeviceVoltage.v220,
          problem: 'Não liga',
        );

        expect(created?.id, 3001);
        expect(captured!.newDevice!.toJson()['voltage'], 'V220');
      },
    );

    test('400 de catálogo no POST vira mensagem amigável com o campo', () async {
      final repo = FakeServiceOrderRepository()
        ..onOpen = (_, _) async => const Err(
          ValidationFailure(
            message:
                "Tipo 'Furadeira' não existe no catálogo; selecione ou crie pelo campo",
            code: 'erro.validacao',
            statusCode: 400,
          ),
        );
      final controller = buildController(repo);
      final messages = <UiMessage>[];
      final sub = controller.messages.listen(messages.add);
      addTearDown(sub.cancel);

      final created = await controller.submitForNewDevice(
        customerId: 15,
        typeBrandModel: TypeBrandModelInput(
          type: 'furadeira',
          brand: 'sem marca',
          model: 's/modelo',
        ),
        colors: const ['preto'],
        problem: 'Não liga',
      );

      expect(created, isNull);
      expect(messages.last, isA<UiError>());
      expect(messages.last.text, contains('Tipo não existe no catálogo'));
      expect(messages.last.text, contains('Selecione ou crie'));
    });

    test('createServiceOrderInput serializa newDevice com tensão', () {
      expect(
        newDeviceInput(DeviceVoltage.batteryDc).toJson()['newDevice'],
        containsPair('voltage', 'BATTERY_DC'),
      );
      final withoutVoltage = newDeviceInput(null).toJson()['newDevice'];
      expect((withoutVoltage as Map).containsKey('voltage'), isFalse);
    });
  });
}
