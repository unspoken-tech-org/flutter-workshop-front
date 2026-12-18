import 'package:dio/dio.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/http/custom_dio.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/core/security/secure_key_value_store.dart';
import 'package:flutter_workshop_front/core/security/security_storage.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/label_scan/label_scan_repository.dart';
import 'package:flutter_workshop_front/services/label_scan/label_scan_service.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:flutter_workshop_front/services/color/color_service.dart';
import 'package:flutter_workshop_front/services/customer/customer_service.dart';
import 'package:flutter_workshop_front/services/customer_contact/customer_contact_service.dart';
import 'package:flutter_workshop_front/services/customer_device/customer_device_service.dart';
import 'package:flutter_workshop_front/services/device_data/device_brand_service.dart';
import 'package:flutter_workshop_front/services/device_data/device_type_service.dart';
import 'package:flutter_workshop_front/services/notification_template/notification_template_service.dart';
import 'package:flutter_workshop_front/services/payment/payment_service.dart';
import 'package:flutter_workshop_front/services/service_order/service_order_service.dart';
import 'package:flutter_workshop_front/services/service_order_photo/service_order_photo_service.dart';
import 'package:flutter_workshop_front/services/technician/technician_service.dart';
import 'package:flutter_workshop_front/services/types_brands_models/type_brand_model_search_service.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/services/whatsapp/whatsapp_session_service.dart';
import 'package:uuid/uuid.dart';

/// Composition root: o grafo de objetos do app, montado uma vez no `main`.
///
/// Entregue às páginas pelo `MultiProvider`
/// (`context.read<ServiceOrderRepository>()`, `context.read<CustomerRepository>()`,
/// `context.read<CatalogRepository>()` e `context.read<AppDependencies>()`);
/// as páginas montam seus controllers a
/// partir daqui, nunca instanciando services. Nenhuma dependência é global ou
/// estática.
class AppDependencies {
  AppDependencies({
    required this.config,
    required this.storage,
    required this.authNotifier,
    required this.authService,
    required this.fontScaleController,
    required this.serviceOrderRepository,
    required this.serviceOrderPhotoRepository,
    required this.customerDeviceRepository,
    required this.customerRepository,
    required this.catalogRepository,
    required this.notificationTemplateRepository,
    required this.whatsAppSessionRepository,
    required this.labelScanRepository,
    required this.updateService,
    required this.uiMessages,
  });

  factory AppDependencies.create(AppConfig config, SecureKeyValueStore store) {
    final storage = SecurityStorage(store, namespace: config.storageNamespace);
    final authNotifier = AuthNotifier();
    final uiMessages = UiMessageBus();
    final dioFactory = CustomDio(
      baseUri: config.baseUri,
      onMessage: uiMessages.publish,
    );

    final authService = AuthService(
      dio: dioFactory.createAuthDio(),
      storage: storage,
      authNotifier: authNotifier,
      devApiKey: config.devApiKey,
    );
    final api = ApiClient(
      dioFactory.createAppDio(
        storage: storage,
        onRefresh: authService.refreshToken,
        authNotifier: authNotifier,
        onCredentialRejected: authService.forceLogout,
      ),
    );

    final paymentService = PaymentService(api);
    final customerContactService = CustomerContactService(api);

    return AppDependencies(
      config: config,
      storage: storage,
      authNotifier: authNotifier,
      authService: authService,
      fontScaleController: FontScaleController(store),
      serviceOrderRepository: ServiceOrderRepository(
        serviceOrderService: ServiceOrderService(api),
        paymentService: paymentService,
        customerContactService: customerContactService,
        notificationTemplateService: NotificationTemplateService(api),
      ),
      serviceOrderPhotoRepository: ServiceOrderPhotoRepository(
        service: ServiceOrderPhotoService(
          api,
          storage: ApiClient(createStorageDio()),
        ),
        clock: DateTime.now,
        idempotencyKeyGenerator: () => const Uuid().v4(),
      ),
      customerDeviceRepository: CustomerDeviceRepository(
        CustomerDeviceService(api),
      ),
      customerRepository: CustomerRepository(CustomerService(api)),
      catalogRepository: CatalogRepository(
        technicianService: TechnicianService(api),
        colorService: ColorService(api),
        deviceTypeService: DeviceTypeService(api),
        deviceBrandService: DeviceBrandService(api),
        searchService: TypeBrandModelSearchService(api),
      ),
      notificationTemplateRepository: NotificationTemplateRepository(
        notificationTemplateService: NotificationTemplateService(api),
      ),
      whatsAppSessionRepository: WhatsAppSessionRepository(
        whatsAppSessionService: WhatsAppSessionService(api),
      ),
      labelScanRepository: LabelScanRepository(LabelScanService(api)),
      updateService: UpdateService(
        feedUrl: config.updateFeedUrl,
        githubOwner: config.githubOwner,
        githubRepo: config.githubRepo,
        releaseTag: config.releaseTag,
      ),
      uiMessages: uiMessages,
    );
  }

  /// Dio do PUT direto no storage (URL assinada absoluta): sem baseUrl, sem
  /// JWT, sem interceptors do app. `sendTimeout` cobre os 2 MB máximos num
  /// link móvel lento (~300 kbit/s); timeout vira `NetworkFailure`.
  static Dio createStorageDio() => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 90),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  final AppConfig config;
  final SecurityStorage storage;
  final AuthNotifier authNotifier;
  final AuthService authService;

  /// Preferência de tamanho da fonte deste dispositivo (`ui_font_scale`).
  final FontScaleController fontScaleController;
  final ServiceOrderRepository serviceOrderRepository;
  final ServiceOrderPhotoRepository serviceOrderPhotoRepository;
  final CustomerDeviceRepository customerDeviceRepository;
  final CustomerRepository customerRepository;
  final CatalogRepository catalogRepository;
  final NotificationTemplateRepository notificationTemplateRepository;
  final WhatsAppSessionRepository whatsAppSessionRepository;
  final LabelScanRepository labelScanRepository;

  final UpdateService updateService;

  /// Mensagens globais (erros de infraestrutura do HTTP); a UI as exibe.
  final UiMessageBus uiMessages;
}
