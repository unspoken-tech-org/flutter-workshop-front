import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/customer_device/input_payment.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_controller.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/fixtures/whatsapp_session_fixture.dart';

void main() {
  group('ServiceOrderDetailsController.canAddPayment (R33)', () {
    Future<(ServiceOrderDetailsController, FakeServiceOrderRepository)> build({
      required StatusEnum status,
      required bool revision,
    }) async {
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onGetById = (_) async =>
          Ok(buildServiceOrder(id: 1001, revision: revision, status: status));
      final controller = ServiceOrderDetailsController(
        orderId: 1001,
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: FakeCustomerDeviceRepository(),
        catalogRepository: FakeCatalogRepository(),
        whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
      );
      addTearDown(controller.dispose);
      await controller.load();
      return (controller, orderRepo);
    }

    InputPayment payment() => InputPayment(
      deviceId: 1001,
      value: const Money.fromCents(15000),
      paymentType: PaymentType.pix,
      category: PaymentCategory.service,
      paymentDate: DateTime(2026),
    );

    test('delivered order allows payment and calls createPayment', () async {
      final (controller, orderRepo) = await build(
        status: StatusEnum.delivered,
        revision: false,
      );
      var calls = 0;
      orderRepo.onCreatePayment = (_) async {
        calls++;
        return const Ok(null);
      };

      expect(controller.canAddPayment, isTrue);
      expect(await controller.addPayment(payment()), isTrue);
      expect(calls, 1);
    });

    test('disposed order blocks payment without calling the API', () async {
      final (controller, orderRepo) = await build(
        status: StatusEnum.disposed,
        revision: false,
      );
      var calls = 0;
      orderRepo.onCreatePayment = (_) async {
        calls++;
        return const Ok(null);
      };

      expect(controller.canAddPayment, isFalse);
      expect(await controller.addPayment(payment()), isFalse);
      expect(calls, 0);
    });

    test('revision order blocks payment even when delivered', () async {
      final (controller, _) = await build(
        status: StatusEnum.delivered,
        revision: true,
      );

      expect(controller.canAddPayment, isFalse);
    });
  });

  group('ServiceOrderDetailsController', () {
    test(
      'loads order, disables payment on revision, and computes warranty preview',
      () async {
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onGetById = (_) async => Ok(
          buildServiceOrder(
            id: 1001,
            revision: true,
            warrantyDays: 90,
            status: StatusEnum.ready,
          ),
        );

        final controller = ServiceOrderDetailsController(
          orderId: 1001,
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: FakeCustomerDeviceRepository(),
          catalogRepository: FakeCatalogRepository(),
          whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
        );
        addTearDown(controller.dispose);

        await controller.load();

        expect(controller.order?.id, 1001);
        expect(controller.canAddPayment, isFalse);
        expect(
          controller.previewWarrantyUntil(DateTime(2026, 11, 1)),
          DateTime(2027, 1, 30),
        );
      },
    );

    test(
      'setRevision emits expired warranty warning and maps 409 has-payments',
      () async {
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onSetRevision = (_, _, _) async => Ok(
          buildServiceOrder(
            id: 1001,
            revision: true,
            warnings: const ['warranty.expired'],
          ),
        );

        final controller = ServiceOrderDetailsController(
          orderId: 1001,
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: FakeCustomerDeviceRepository(),
          catalogRepository: FakeCatalogRepository(),
          whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
        );
        addTearDown(controller.dispose);

        final messages = <UiMessage>[];
        final sub = controller.messages.listen(messages.add);
        addTearDown(sub.cancel);

        final ok = await controller.setRevision(
          revision: true,
          originOrderId: 900,
        );
        expect(ok, isTrue);
        expect(messages.last.text, contains('garantia de origem vencida'));

        orderRepo.onSetRevision = (_, _, _) async => const Err(
          ConflictFailure(
            message: '',
            code: 'service-order.has-payments',
            statusCode: 409,
          ),
        );

        final failed = await controller.setRevision(revision: true);
        expect(failed, isFalse);
        expect(messages.last, isA<UiError>());
      },
    );

    test(
      'updateOrder sends UpdateServiceOrderInput and undoClose reloads state',
      () async {
        UpdateServiceOrderInput? capturedInput;
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onUpdate = (_, input) async {
          capturedInput = input;
          return Ok(buildServiceOrder(id: 1001, problem: 'Novo problema'));
        };
        orderRepo.onUndoClose = (_) async =>
            Ok(buildServiceOrder(id: 1001, status: StatusEnum.ready));

        final controller = ServiceOrderDetailsController(
          orderId: 1001,
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: FakeCustomerDeviceRepository(),
          catalogRepository: FakeCatalogRepository(),
          whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
        );
        addTearDown(controller.dispose);

        final updated = await controller.updateOrder(
          const UpdateServiceOrderInput(problem: 'Novo problema'),
        );
        expect(updated, isTrue);
        expect(capturedInput?.toJson(), {'problem': 'Novo problema'});

        final undone = await controller.undoClose();
        expect(undone, isTrue);
        expect(controller.order?.status, StatusEnum.ready);
      },
    );
  });

  group('ServiceOrderDetailsController — notificações (WORKS-16)', () {
    ServiceOrderDetailsController build(
      FakeServiceOrderRepository repo, {
      FakeWhatsAppSessionRepository? whatsAppRepo,
    }) {
      final controller = ServiceOrderDetailsController(
        orderId: 1001,
        serviceOrderRepository: repo,
        customerDeviceRepository: FakeCustomerDeviceRepository(),
        catalogRepository: FakeCatalogRepository(),
        whatsAppSessionRepository:
            whatsAppRepo ?? FakeWhatsAppSessionRepository(),
      );
      addTearDown(controller.dispose);
      return controller;
    }

    test('readyTemplate só existe quando o template está habilitado', () async {
      final repo = FakeServiceOrderRepository()
        ..onGetNotificationTemplate = (key) async =>
            Ok(NotificationTemplate(key: key, body: 'x', enabled: false));
      final controller = build(repo);

      await controller.loadNotificationSettings();

      expect(controller.readyTemplate, isNull);
      expect(controller.readyNotificationPolicy.canNotify, isFalse);
      expect(controller.readyNotificationBlockedReasons, [
        'Envio automático desabilitado. Ative em Configurações → Mensagens.',
      ]);
    });

    test(
      'falha ao reler o template mantém o último template carregado',
      () async {
        final repo = FakeServiceOrderRepository()
          ..onGetNotificationTemplate = (key) async =>
              Ok(NotificationTemplate(key: key, body: 'x', enabled: true));
        final controller = build(repo);

        await controller.loadNotificationSettings();
        expect(controller.readyTemplate, isNotNull);

        // Reler imediatamente antes do modal pode falhar sem rede: o envio já
        // configurado não pode desaparecer.
        repo.onGetNotificationTemplate = (_) async =>
            const Err(NetworkFailure());
        await controller.loadNotificationSettings();

        expect(controller.readyTemplate, isNotNull);
        expect(controller.readyNotificationPolicy.canNotify, isTrue);
      },
    );

    test(
      'template habilitado e WhatsApp conectado: envio liberado sem avisos',
      () async {
        final repo = FakeServiceOrderRepository()
          ..onGetNotificationTemplate = (key) async =>
              Ok(NotificationTemplate(key: key, body: 'x', enabled: true));
        final controller = build(repo);

        await controller.loadNotificationSettings();

        expect(controller.readyTemplate, isNotNull);
        expect(controller.readyNotificationPolicy.canNotify, isTrue);
        expect(controller.readyNotificationBlockedReasons, isEmpty);
      },
    );

    test('WhatsApp desconectado bloqueia o envio no modal PRONTO', () async {
      final repo = FakeServiceOrderRepository()
        ..onGetNotificationTemplate = (key) async =>
            Ok(NotificationTemplate(key: key, body: 'x', enabled: true));
      final controller = build(
        repo,
        whatsAppRepo: FakeWhatsAppSessionRepository(
          statusResult: Ok(buildWhatsAppSession(connected: false)),
        ),
      );

      await controller.loadNotificationSettings();

      expect(controller.readyTemplate, isNotNull);
      expect(controller.readyNotificationPolicy.canNotify, isFalse);
      expect(controller.readyNotificationBlockedReasons, [
        'A sessão do WhatsApp caiu. Reconecte em Configurações → Mensagens.',
      ]);
    });

    test(
      'falha ao consultar a conexão bloqueia o envio por precaução',
      () async {
        final repo = FakeServiceOrderRepository()
          ..onGetNotificationTemplate = (key) async =>
              Ok(NotificationTemplate(key: key, body: 'x', enabled: true));
        final controller = build(
          repo,
          whatsAppRepo: FakeWhatsAppSessionRepository(
            statusResult: const Err(NetworkFailure()),
          ),
        );

        await controller.loadNotificationSettings();

        expect(controller.readyNotificationPolicy.canNotify, isFalse);
        expect(controller.readyNotificationBlockedReasons, [
          'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
        ]);
      },
    );

    test(
      'variáveis da prévia usam saldo = valor − pagamentos de serviços',
      () async {
        final repo = FakeServiceOrderRepository()
          ..onGetById = (_) async => Ok(
            buildServiceOrder(
              id: 1001,
              serviceValue: const Money.fromCents(20000),
              payments: [
                ServiceOrderPayment(
                  id: 1,
                  paymentDate: DateTime(2026, 12, 1),
                  paymentType: 'pix',
                  paymentValue: const Money.fromCents(5000),
                  category: 'servicos',
                ),
                ServiceOrderPayment(
                  id: 2,
                  paymentDate: DateTime(2026, 12, 1),
                  paymentType: 'pix',
                  paymentValue: const Money.fromCents(3000),
                  category: 'taxa_orcamento',
                ),
              ],
            ),
          );
        final controller = build(repo);
        await controller.load();

        final variables = controller.readyMessageVariables()!;

        expect(variables.values, {
          'cliente': 'Maria Silva',
          'os': '1001',
          'aparelho': 'Televisor Samsung UN50',
          'valor': 'R\$ 200,00',
          'saldo': 'R\$ 150,00',
          'acessorios': 'nenhum acessório',
          'defeito': 'Não liga',
          'laudo': 'laudo não informado',
          'garantia': 'sem garantia',
        });
      },
    );

    test(
      'variáveis da prévia formatam acessórios e garantia como a API',
      () async {
        final repo = FakeServiceOrderRepository()
          ..onGetById = (_) async => Ok(
            buildServiceOrder(
              id: 1001,
              problem: 'Não liga',
              budget: 'Troca da placa principal',
              warrantyUntil: DateTime(2027, 3, 12),
              accessories: const [
                ServiceOrderAccessory(id: 1, name: 'carregador'),
                ServiceOrderAccessory(id: 2, name: 'capa'),
                ServiceOrderAccessory(id: 3, name: 'película'),
              ],
            ),
          );
        final controller = build(repo);
        await controller.load();

        final variables = controller.readyMessageVariables()!;

        expect(variables.accessories, 'carregador, capa e película');
        expect(variables.warranty, '12/03/2027');
        expect(variables.values['acessorios'], 'carregador, capa e película');
        expect(variables.values['garantia'], '12/03/2027');

        final twoRepo = FakeServiceOrderRepository()
          ..onGetById = (_) async => Ok(
            buildServiceOrder(
              id: 1001,
              warrantyUntil: DateTime(2026, 5, 9),
              accessories: const [
                ServiceOrderAccessory(id: 1, name: 'carregador'),
                ServiceOrderAccessory(id: 2, name: 'capa'),
              ],
            ),
          );
        final twoController = build(twoRepo);
        await twoController.load();

        final two = twoController.readyMessageVariables()!;
        expect(two.accessories, 'carregador e capa');
        expect(two.warranty, '09/05/2026');
      },
    );

    test('changeStatus repassa os campos de notificação', () async {
      final repo = FakeServiceOrderRepository()
        ..onChangeStatus = (_, status) async {
          return Ok(buildServiceOrder(id: 1001, status: status));
        }
        ..onGetById = (_) async {
          return Ok(buildServiceOrder(id: 1001, status: StatusEnum.ready));
        };
      final controller = build(repo);
      final messages = <UiMessage>[];
      final sub = controller.messages.listen(messages.add);
      addTearDown(sub.cancel);

      final ok = await controller.changeStatus(
        StatusEnum.ready,
        notification: const StatusChangeNotification(
          notifyCustomer: true,
          notifyPhoneId: 2,
        ),
      );

      expect(ok, isTrue);
      expect(repo.lastStatusNotification?.notifyCustomer, isTrue);
      expect(repo.lastStatusNotification?.notifyPhoneId, 2);
      expect(
        messages.last.text,
        'Status alterado para Pronto. '
        'Envio da mensagem registrado na aba Contatos.',
      );
    });

    test(
      'changeStatus com notificação recarrega a OS para refletir o novo contato',
      () async {
        final newContact = ServiceOrderContact(
          id: 99,
          type: 'whatsapp',
          conversation: 'Olá Maria, sua OS #1001 está pronta!',
          phone: '11999998888',
          automated: true,
          deliveryStatus: 'SENT',
          hasMadeContact: true,
          lastContact: DateTime(2026, 12, 3),
          deviceStatus: StatusEnum.ready.dbName,
        );
        final repo = FakeServiceOrderRepository()
          ..onChangeStatus = (_, status) async {
            return Ok(
              buildServiceOrder(
                id: 1001,
                status: status,
                customerContacts: const [],
              ),
            );
          }
          ..onGetById = (_) async {
            return Ok(
              buildServiceOrder(
                id: 1001,
                status: StatusEnum.ready,
                customerContacts: [newContact],
              ),
            );
          };
        final controller = build(repo);

        final ok = await controller.changeStatus(
          StatusEnum.ready,
          notification: const StatusChangeNotification(
            notifyCustomer: true,
            notifyPhoneId: 2,
          ),
        );

        expect(ok, isTrue);
        expect(controller.order?.customerContacts, hasLength(1));
        expect(controller.order?.customerContacts.single.id, 99);
      },
    );

    test('markContactSent confirma o envio manual e recarrega a OS', () async {
      final markedIds = <int>[];
      var loads = 0;
      final repo = FakeServiceOrderRepository()
        ..onMarkContactSent = (id) async {
          markedIds.add(id);
          return const Ok(null);
        }
        ..onGetById = (_) async {
          loads++;
          return Ok(buildServiceOrder(id: 1001));
        };
      final controller = build(repo);

      final ok = await controller.markContactSent(9);

      expect(ok, isTrue);
      expect(markedIds, [9]);
      expect(loads, 1);
    });
  });

  group('ServiceOrderDetailsController — tensão e catálogo (WORKS-164)', () {
    ServiceOrderDetailsController build(
      FakeServiceOrderRepository orderRepo, {
      FakeCustomerDeviceRepository? deviceRepo,
    }) {
      final controller = ServiceOrderDetailsController(
        orderId: 1001,
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: deviceRepo ?? FakeCustomerDeviceRepository(),
        catalogRepository: FakeCatalogRepository(),
        whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
      );
      addTearDown(controller.dispose);
      return controller;
    }

    test(
      'updatePhysicalDevice envia o enum e limpa com string vazia',
      () async {
        final orderRepo = FakeServiceOrderRepository()
          ..onGetById = (_) async => Ok(buildServiceOrder(id: 1001));
        final payloads = <Map<String, dynamic>>[];
        final deviceRepo = FakeCustomerDeviceRepository()
          ..onUpdate = (id, input) async {
            payloads.add(input.toJson());
            return Ok(buildCustomerDeviceDetail(id: id));
          };
        final controller = build(orderRepo, deviceRepo: deviceRepo);
        await controller.load();

        expect(
          await controller.updatePhysicalDevice(
            const UpdateCustomerDeviceInput(voltage: DeviceVoltage.v127),
          ),
          isTrue,
        );
        expect(
          await controller.updatePhysicalDevice(
            const UpdateCustomerDeviceInput(clearVoltage: true),
          ),
          isTrue,
        );

        expect(payloads, [
          {'voltage': 'V127'},
          {'voltage': ''},
        ]);
      },
    );

    test('400 de catálogo no PATCH vira mensagem amigável', () async {
      final orderRepo = FakeServiceOrderRepository()
        ..onGetById = (_) async => Ok(buildServiceOrder(id: 1001));
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onUpdate = (_, _) async => const Err(
          ValidationFailure(
            message:
                "Marca 'Electroluxx' não existe no catálogo; selecione ou crie",
            code: 'erro.validacao',
            statusCode: 400,
          ),
        );
      final controller = build(orderRepo, deviceRepo: deviceRepo);
      await controller.load();
      final messages = <UiMessage>[];
      final sub = controller.messages.listen(messages.add);
      addTearDown(sub.cancel);

      final ok = await controller.updatePhysicalDevice(
        const UpdateCustomerDeviceInput(label: 'Sala'),
      );

      expect(ok, isFalse);
      expect(messages.last, isA<UiError>());
      expect(messages.last.text, contains('Marca não existe no catálogo'));
      expect(messages.last.text, contains('Selecione ou crie'));
    });
  });
}
