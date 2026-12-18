import 'dart:async';

import 'package:flutter_workshop_front/widgets/service_order/notify_customer_controls.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/core/validation/catalog_validation_error.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';
import 'package:flutter_workshop_front/models/whatsapp/auto_notification_policy.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:uuid/uuid.dart';

class NewServiceOrderController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  NewServiceOrderController({
    required ServiceOrderRepository serviceOrderRepository,
    required CustomerDeviceRepository customerDeviceRepository,
    required CatalogRepository catalogRepository,
    required CustomerRepository customerRepository,
    required WhatsAppSessionRepository whatsAppSessionRepository,
    String Function()? idempotencyKeyGenerator,
  }) : _serviceOrderRepository = serviceOrderRepository,
       _catalogRepository = catalogRepository,
       _customerRepository = customerRepository,
       _customerDeviceRepository = customerDeviceRepository,
       _whatsAppSessionRepository = whatsAppSessionRepository,
       _generateKey = idempotencyKeyGenerator ?? (() => const Uuid().v4()) {
    lookupCommand = Command<String, List<CustomerLookupItem>>(_lookup)
      ..addListener(notifyListeners);
    searchAccessoriesCommand = Command<({String? q, int? typeId}), void>(
      _searchAccessories,
    )..addListener(notifyListeners);
    submitCommand = Command<CreateServiceOrderInput, ServiceOrder>(_submit)
      ..addListener(notifyListeners);
  }

  final ServiceOrderRepository _serviceOrderRepository;
  final CustomerDeviceRepository _customerDeviceRepository;
  final CatalogRepository _catalogRepository;
  final CustomerRepository _customerRepository;
  final WhatsAppSessionRepository _whatsAppSessionRepository;

  List<String> _deviceTypes = const [];
  List<String> _deviceBrands = const [];
  List<ColorModel> _colors = const [];
  List<String> get deviceTypes => _deviceTypes;
  List<String> get deviceBrands => _deviceBrands;
  List<ColorModel> get colors => _colors;

  NotificationTemplate? _createdTemplate;
  WhatsAppSession? _whatsAppSession;
  bool _notifyCustomer = true;
  int? _notifyPhoneId;
  List<CustomerPhones> _notifyPhones = const [];
  int? _notifyPhonesCustomerId;
  bool _settingsLoading = false;

  /// `true` enquanto o template e a conexão do WhatsApp são consultados; a UI
  /// não exibe avisos de bloqueio nesse intervalo.
  bool get settingsLoading => _settingsLoading;

  /// Template `SERVICE_ORDER_CREATED` + conexão do WhatsApp: só com os dois
  /// disponíveis a Nova OS oferece a confirmação automática.
  AutoNotificationPolicy get notificationPolicy => AutoNotificationPolicy.from(
    template: _createdTemplate,
    session: _whatsAppSession,
  );

  /// `true` quando o template e o WhatsApp permitem o envio automático.
  bool get canNotifyOnCreate => notificationPolicy.canNotify;

  /// Motivos exibidos no checkbox bloqueado da Nova OS.
  List<String> get notifyBlockedReasons =>
      _settingsLoading ? const [] : notificationPolicy.messages;

  /// Checkbox "Enviar confirmação por WhatsApp" (marcado por padrão).
  bool get notifyCustomer => _notifyCustomer;

  /// Telefone escolhido para a confirmação; `null` usa o principal.
  int? get notifyPhoneId => _notifyPhoneId;

  /// Telefone efetivamente enviado: o escolhido ou o pré-selecionado no
  /// seletor (principal ou primeiro), para não depender do principal na API.
  int? get effectiveNotifyPhoneId =>
      _notifyPhoneId ?? defaultNotifyPhoneId(_notifyPhones);

  /// Telefones do cliente selecionado, para o seletor da confirmação.
  List<CustomerPhones> get notifyPhones => _notifyPhones;

  /// Consulta o template de confirmação de abertura e a conexão do WhatsApp.
  /// Falhas apenas bloqueiam o checkbox: a criação da OS nunca depende delas.
  /// Chamadas concorrentes reaproveitam a consulta em andamento.
  Future<void> loadNotificationSettings() {
    return _notificationSettingsInFlight ??= _reloadNotificationSettings()
        .whenComplete(() {
          _notificationSettingsInFlight = null;
        });
  }

  Future<void>? _notificationSettingsInFlight;

  Future<void> _reloadNotificationSettings() async {
    _settingsLoading = true;
    notifyListeners();
    try {
      await _loadNotificationSettings();
    } finally {
      _settingsLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadNotificationSettings() async {
    final templateResult = await _serviceOrderRepository
        .getNotificationTemplate(
          NotificationTemplateKey.serviceOrderCreated.apiValue,
        );
    _createdTemplate = switch (templateResult) {
      Ok(:final value) => value,
      Err() => null,
    };
    final sessionResult = await _whatsAppSessionRepository.status();
    _whatsAppSession = switch (sessionResult) {
      Ok(:final value) => value,
      Err() => null,
    };
    if (!canNotifyOnCreate) _notifyCustomer = false;
    final customer = _selectedCustomer;
    if (canNotifyOnCreate && customer != null) {
      await _loadNotifyPhones(customer.customerId);
    }
  }

  void setNotifyCustomer(bool value) {
    _notifyCustomer = canNotifyOnCreate && value;
    notifyListeners();
  }

  void setNotifyPhone(int? phoneId) {
    _notifyPhoneId = phoneId;
    notifyListeners();
  }

  /// Telefones do cliente (com apelido e id) para o seletor. Em falha o
  /// seletor mostra só "Telefone principal" e a API usa o principal.
  Future<void> _loadNotifyPhones(int customerId) async {
    if (_notifyPhonesCustomerId == customerId) return;
    _notifyPhonesCustomerId = customerId;
    final result = await _customerRepository.getCustomer(customerId);
    if (_selectedCustomer?.customerId != customerId) return;
    _notifyPhones = switch (result) {
      Ok(:final value) => [
        for (final phone in value.phones)
          CustomerPhones(
            id: phone.idCellphone,
            number: phone.number,
            isMain: phone.main,
            name: phone.name,
          ),
      ],
      Err() => const [],
    };
    notifyListeners();
  }

  OperationalAlerts? _operationalAlerts;

  /// Ciclo médio de reparo e alertas operacionais (WORKS-12); `null` enquanto
  /// não carregou ou quando a API não expõe o objeto.
  OperationalAlerts? get operationalAlerts => _operationalAlerts;

  /// Carrega o ciclo médio de reparo (geral e por tipo) exibido na Nova OS.
  ///
  /// É informação acessória: em falha o cadastro segue sem o indicador e
  /// nenhum aviso é exibido, para não atrapalhar o preenchimento.
  Future<void> loadStatistics() async {
    final result = await _serviceOrderRepository.getStatistics();
    if (result case Ok(:final value)) {
      _operationalAlerts = value.operationalAlerts;
      notifyListeners();
    }
  }

  /// Carrega tipos, marcas, cores e acessórios cadastrados (passos 2 e 3).
  Future<void> loadCatalog() async {
    final types = await _catalogRepository.getAllDeviceTypes();
    final brands = await _catalogRepository.getAllDeviceBrands();
    final colors = await _catalogRepository.getColors();
    if (types case Ok(:final value)) {
      _deviceTypes = value.map((t) => t.typeName).toList();
    }
    if (brands case Ok(:final value)) {
      _deviceBrands = value.map((b) => b.brand).toList();
    }
    if (colors case Ok(:final value)) _colors = value;
    notifyListeners();
    await loadAccessories();
  }

  /// Cadastro rápido de cliente (passo 1) e seleção imediata.
  ///
  /// `cpf` e `gender` são obrigatórios no `POST /v1/customer` para pessoa
  /// física (o `gender` não é enviado quando o documento é CNPJ).
  Future<CustomerLookupItem?> createQuickCustomer({
    required String name,
    required String phone,
    required String cpf,
    String? gender,
    String? notes,
    List<({String name, String number})> secondaryPhones = const [],
  }) async {
    final intent = _selectionIntent;
    final result = await _customerRepository.createCustomer(
      InputCustomer(
        name: name,
        cpf: cpf,
        gender: gender,
        notes: notes,
        phones: [
          InputCustomerPhone(number: phone, isPrimary: true),
          for (final p in secondaryPhones)
            InputCustomerPhone(number: p.number, name: p.name),
        ],
      ),
    );
    switch (result) {
      case Ok(:final value):
        final item = CustomerLookupItem(
          customerId: value.customerId,
          name: value.name,
          cpf: cpf,
          primaryPhone: phone,
          notes: notes,
          matchedBy: CustomerLookupMatch.customer,
        );
        if (intent == _selectionIntent) await selectCustomer(item);
        return item;
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível cadastrar o cliente.');
        return null;
    }
  }

  void setAccessories(List<String> names) {
    _selectedAccessories
      ..clear()
      ..addAll(names);
  }

  final String Function() _generateKey;

  late final Command<String, List<CustomerLookupItem>> lookupCommand;
  late final Command<({String? q, int? typeId}), void> searchAccessoriesCommand;
  late final Command<CreateServiceOrderInput, ServiceOrder> submitCommand;

  /// Número da última escolha de cliente ou carga da rota. Uma resposta só vale
  /// se ainda for da última intenção: a última escolha sempre vence.
  int _selectionIntent = 0;

  int _currentStep = 0;
  List<CustomerLookupItem> _lookupResults = const [];
  CustomerLookupItem? _selectedCustomer;
  List<CustomerDeviceSummary> _customerDevices = const [];
  CustomerDeviceSummary? _selectedDevice;
  bool _creatingNewDevice = false;

  List<AccessoryItem> _accessoryResults = const [];
  List<AccessoryItem> _accessorySuggestions = const [];
  final List<String> _selectedAccessories = [];

  String? _currentIdempotencyKey;

  int get currentStep => _currentStep;
  List<CustomerLookupItem> get lookupResults => _lookupResults;
  CustomerLookupItem? get selectedCustomer => _selectedCustomer;
  List<CustomerDeviceSummary> get customerDevices => _customerDevices;
  CustomerDeviceSummary? get selectedDevice => _selectedDevice;
  bool get creatingNewDevice => _creatingNewDevice;
  List<AccessoryItem> get accessoryResults => _accessoryResults;
  List<AccessoryItem> get accessorySuggestions => _accessorySuggestions;
  List<String> get selectedAccessories =>
      List.unmodifiable(_selectedAccessories);

  void setStep(int step) {
    _currentStep = step.clamp(0, 2);
    notifyListeners();
  }

  Future<void> lookup(String query) => lookupCommand.execute(query);

  Future<Result<List<CustomerLookupItem>>> _lookup(String query) async {
    final result = await _customerDeviceRepository.lookupCustomers(
      query: query,
      page: 0,
      size: 20,
    );
    switch (result) {
      case Ok(:final value):
        _lookupResults = value.content;
        notifyListeners();
        return Ok(value.content);
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível buscar clientes.');
        return Err(failure);
    }
  }

  /// Seleciona o cliente e carrega os aparelhos dele. Devolve `false` quando
  /// outra escolha (ou a carga da rota) substituiu esta antes de a carga acabar:
  /// nada desta escolha é aplicado nesse caso.
  Future<bool> selectCustomer(CustomerLookupItem item) async {
    final intent = ++_selectionIntent;
    if (_selectedCustomer?.customerId != item.customerId) {
      _customerDevices = const [];
      _notifyPhones = const [];
      _notifyPhoneId = null;
      _notifyPhonesCustomerId = null;
    }
    _selectedCustomer = item;
    if (canNotifyOnCreate) unawaited(_loadNotifyPhones(item.customerId));
    _selectedDevice = null;
    _creatingNewDevice = false;
    _currentStep = 1;
    notifyListeners();
    await _loadDevices(item.customerId, intent);
    if (intent != _selectionIntent) return false;
    final matchedId = item.matchedCustomerDeviceId;
    if (matchedId != null) {
      for (final d in _customerDevices) {
        if (d.id == matchedId) {
          _selectedDevice = d;
          notifyListeners();
          break;
        }
      }
    }
    return true;
  }

  /// Abre a Nova OS com o cliente da ficha já selecionado (D-17), sem repetir
  /// a busca do Passo 1. Devolve `null` quando a carga falha, para a página
  /// seguir no Passo 1 normal, ou quando o usuário escolheu outro cliente
  /// enquanto ela carregava.
  Future<CustomerLookupItem?> loadCustomer(int customerId) async {
    final intent = _selectionIntent;
    final result = await _customerRepository.getCustomer(customerId);
    switch (result) {
      case Ok(:final value):
        if (intent != _selectionIntent) return null;
        final primaryPhone =
            value.phones.where((phone) => phone.main).firstOrNull ??
            value.phones.firstOrNull;
        final item = CustomerLookupItem(
          customerId: value.customerId,
          name: value.name,
          cpf: value.cpf,
          primaryPhone: primaryPhone?.number,
          matchedBy: CustomerLookupMatch.customer,
        );
        final applied = await selectCustomer(item);
        return applied ? item : null;
      case Err(:final failure):
        if (intent == _selectionIntent) {
          emitFailure(
            failure,
            'Não foi possível carregar o cliente. Selecione-o para continuar.',
          );
        }
        return null;
    }
  }

  /// Carrega a OS entregue que deve ser sugerida como origem da revisão (A13).
  /// Devolve `null` em falha para a página seguir sem a sugestão.
  Future<ServiceOrder?> loadOriginOrder(int orderId) async {
    final result = await _serviceOrderRepository.getById(orderId);
    switch (result) {
      case Ok(:final value):
        return value;
      case Err(:final failure):
        emitFailure(
          failure,
          'Não foi possível carregar a OS de origem. A sugestão de revisão foi ignorada.',
        );
        return null;
    }
  }

  /// Carrega os aparelhos do cliente da escolha [intent]. Uma resposta que já
  /// não é da última escolha é descartada, sem aviso de erro.
  Future<void> _loadDevices(int customerId, int intent) async {
    final result = await _customerDeviceRepository.listByCustomer(customerId);
    if (intent != _selectionIntent) return;
    switch (result) {
      case Ok(:final value):
        _customerDevices = value;
      case Err(:final failure):
        emitFailure(
          failure,
          'Não foi possível carregar os aparelhos do cliente.',
        );
    }
    notifyListeners();
  }

  void selectExistingDevice(CustomerDeviceSummary device) {
    _selectedDevice = device;
    _cloneSource = null;
    _creatingNewDevice = false;
    _currentStep = 2;
    notifyListeners();
    unawaited(loadAccessories(typeId: device.typeId));
  }

  /// Aparelho usado como modelo em "Clonar Aparelho" (Decisão 5), ou `null`.
  CustomerDeviceSummary? get cloneSource => _cloneSource;
  CustomerDeviceSummary? _cloneSource;

  void startNewDevice({CustomerDeviceSummary? cloneFrom}) {
    _selectedDevice = null;
    _cloneSource = cloneFrom;
    _creatingNewDevice = true;
    _currentStep = 2;
    notifyListeners();
    unawaited(loadAccessories());
  }

  Future<void> loadAccessories({String? query, int? typeId}) =>
      searchAccessoriesCommand.execute((q: query, typeId: typeId));

  Future<Result<void>> _searchAccessories(
    ({String? q, int? typeId}) args,
  ) async {
    final result = await _serviceOrderRepository.searchAccessories(
      query: args.q,
      typeId: args.typeId,
    );
    switch (result) {
      case Ok(:final value):
        _accessoryResults = value.results;
        _accessorySuggestions = value.suggestions;
        notifyListeners();
        return const Ok(null);
      case Err(:final failure):
        return Err(failure);
    }
  }

  void toggleAccessory(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (_selectedAccessories.contains(trimmed)) {
      _selectedAccessories.remove(trimmed);
    } else {
      _selectedAccessories.add(trimmed);
    }
    notifyListeners();
  }

  Future<ServiceOrder?> submitForExistingDevice({
    required int customerDeviceId,
    required String problem,
    String? observation,
    Money? budgetFee,
    int? technicianId,
    bool urgency = false,
    bool revision = false,
    int? originOrderId,
    int? warrantyDays = 90,
    String? labelScanId,
    VoidCallback? onLabelScanAlreadyUsed,
  }) async {
    final input = CreateServiceOrderInput(
      customerDeviceId: customerDeviceId,
      labelScanId: labelScanId,
      problem: problem,
      observation: observation,
      budgetFee: revision ? null : budgetFee,
      technicianId: technicianId,
      urgency: urgency,
      revision: revision,
      originOrderId: originOrderId,
      warrantyDays: warrantyDays,
      accessories: List<String>.from(_selectedAccessories),
      notifyCustomer: canNotifyOnCreate ? _notifyCustomer : null,
      notifyPhoneId: canNotifyOnCreate && _notifyCustomer
          ? effectiveNotifyPhoneId
          : null,
    );
    return _execute(input, onLabelScanAlreadyUsed);
  }

  Future<ServiceOrder?> submitForNewDevice({
    required int customerId,
    required TypeBrandModelInput typeBrandModel,
    required List<String> colors,
    String? serialNumber,
    String? label,
    String? physicalNotes,
    DeviceVoltage? voltage,
    required String problem,
    String? observation,
    Money? budgetFee,
    int? technicianId,
    bool urgency = false,
    int? warrantyDays = 90,
    String? labelScanId,
    VoidCallback? onLabelScanAlreadyUsed,
  }) async {
    final input = CreateServiceOrderInput(
      labelScanId: labelScanId,
      newDevice: NewDeviceForOrderInput(
        customerId: customerId,
        typeBrandModel: typeBrandModel,
        colors: colors,
        serialNumber: serialNumber,
        label: label,
        physicalNotes: physicalNotes,
        voltage: voltage,
      ),
      problem: problem,
      observation: observation,
      budgetFee: budgetFee,
      technicianId: technicianId,
      urgency: urgency,
      warrantyDays: warrantyDays,
      accessories: List<String>.from(_selectedAccessories),
      notifyCustomer: canNotifyOnCreate ? _notifyCustomer : null,
      notifyPhoneId: canNotifyOnCreate && _notifyCustomer
          ? effectiveNotifyPhoneId
          : null,
    );
    return _execute(input, onLabelScanAlreadyUsed);
  }

  /// [onLabelScanAlreadyUsed] avisa a tela para descartar o `labelScanId`
  /// rejeitado (`409 label-scan.already-used`), permitindo salvar sem ele.
  Future<ServiceOrder?> _execute(
    CreateServiceOrderInput input,
    VoidCallback? onLabelScanAlreadyUsed,
  ) async {
    final res = await submitCommand.execute(input);
    switch (res) {
      case Ok(:final value):
        return value;
      case Err(:final failure):
        if (isLabelScanAlreadyUsed(failure)) onLabelScanAlreadyUsed?.call();
        return null;
      case null:
        return null;
    }
  }

  Future<Result<ServiceOrder>> _submit(CreateServiceOrderInput input) async {
    _currentIdempotencyKey ??= _generateKey();
    final result = await _serviceOrderRepository.open(
      input,
      idempotencyKey: _currentIdempotencyKey!,
    );
    switch (result) {
      case Ok(:final value):
        _currentIdempotencyKey = null;
        if (value.hasWarrantyExpiredWarning) {
          emitSuccess(
            'OS ${value.code} aberta em revisão (aviso: garantia de origem vencida).',
          );
        } else if (value.hasWarrantyNoneWarning) {
          emitSuccess(
            'OS ${value.code} aberta em revisão (aviso: OS de origem sem garantia).',
          );
        } else {
          emitSuccess('OS ${value.code} aberta com sucesso!');
        }
        return Ok(value);
      case Err(:final failure):
        if (failure is ConflictFailure) {
          _currentIdempotencyKey = null;
        }
        final catalogError = catalogValidationErrorMessage(failure);
        if (isLabelScanAlreadyUsed(failure)) {
          emitError(labelScanAlreadyUsedMessage);
        } else if (catalogError != null) {
          emitError(catalogError);
        } else {
          emitFailure(failure, 'Não foi possível abrir a ordem de serviço.');
        }
        return Err(failure);
    }
  }

  static const labelScanAlreadyUsedMessage =
      'Esta leitura de etiqueta já foi usada. Faça uma nova leitura ou '
      'salve sem ela.';

  static bool isLabelScanAlreadyUsed(AppFailure failure) =>
      failure is ConflictFailure && failure.code == 'label-scan.already-used';

  /// Grava série (e tensão, só se o candidato ainda não tinha) no aparelho
  /// `MODEL_WITHOUT_SERIAL` escolhido, consumindo [labelScanId] no PATCH.
  /// Nunca limpa a tensão. Devolve `true` em sucesso; o aparelho é
  /// selecionado e a OS seguinte **não** reenvia o `labelScanId`.
  Future<bool> attachScanToExistingDevice({
    required int customerDeviceId,
    required String? serialNumber,
    required DeviceVoltage? scannedVoltage,
    required DeviceVoltage? candidateVoltage,
    required String labelScanId,
  }) async {
    final serial = serialNumber?.trim();
    final result = await _customerDeviceRepository.update(
      customerDeviceId,
      UpdateCustomerDeviceInput(
        serialNumber: serial == null || serial.isEmpty ? null : serial,
        voltage: candidateVoltage == null ? scannedVoltage : null,
        labelScanId: labelScanId,
      ),
    );
    switch (result) {
      case Ok():
        final customer = _selectedCustomer;
        if (customer != null) {
          await _loadDevices(customer.customerId, _selectionIntent);
        }
        for (final d in _customerDevices) {
          if (d.id == customerDeviceId) {
            selectExistingDevice(d);
            break;
          }
        }
        return true;
      case Err(:final failure):
        final catalogError = catalogValidationErrorMessage(failure);
        if (isLabelScanAlreadyUsed(failure)) {
          emitError(labelScanAlreadyUsedMessage);
        } else if (catalogError != null) {
          emitError(catalogError);
        } else {
          emitFailure(failure, 'Não foi possível atualizar o aparelho.');
        }
        return false;
    }
  }

  @override
  void dispose() {
    lookupCommand.dispose();
    searchAccessoriesCommand.dispose();
    submitCommand.dispose();
    super.dispose();
  }
}
