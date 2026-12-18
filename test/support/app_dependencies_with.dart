import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';

import 'in_memory_secure_key_value_store.dart';

/// Grafo real de [AppDependencies], trocando só o [UpdateService].
AppDependencies appDependenciesWith(UpdateService updateService) {
  final base = AppDependencies.create(
    AppConfig.fromValues(
      baseUrl: 'https://api.test',
      devApiKey: 'dev-key',
      isReleaseMode: false,
      isDebugMode: true,
    ),
    InMemorySecureKeyValueStore(),
  );
  return AppDependencies(
    config: base.config,
    storage: base.storage,
    authNotifier: base.authNotifier,
    authService: base.authService,
    fontScaleController: base.fontScaleController,
    serviceOrderRepository: base.serviceOrderRepository,
    serviceOrderPhotoRepository: base.serviceOrderPhotoRepository,
    customerDeviceRepository: base.customerDeviceRepository,
    customerRepository: base.customerRepository,
    catalogRepository: base.catalogRepository,
    notificationTemplateRepository: base.notificationTemplateRepository,
    whatsAppSessionRepository: base.whatsAppSessionRepository,
    labelScanRepository: base.labelScanRepository,
    updateService: updateService,
    uiMessages: base.uiMessages,
  );
}
