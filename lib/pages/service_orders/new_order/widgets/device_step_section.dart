import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/label_scan/label_scan_result.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_flow.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:provider/provider.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/exceptions/requisition_exception.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/models/types_brands_models/types_brands_models.dart';
import 'package:flutter_workshop_front/widgets/form_fields/multi_select_color_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/type_brand_model_autocomplete_form_field.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_form_guard.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/device_voltage_field.dart';
import 'package:material_symbols_icons/symbols.dart';

class DeviceStepSection extends StatefulWidget {
  final NewOrderCustomer customer;
  final List<NewOrderDevice> customerDevices;
  final NewOrderDevice? selectedDevice;
  final String? highlightedApCode;
  final NewDeviceDraft? newDeviceDraft;
  final bool showNewDeviceForm;

  /// Ciclo médio de reparo por tipo (WORKS-12); `null` esconde o indicador.
  final OperationalAlerts? operationalAlerts;

  final void Function(NewOrderDevice device) onSelectExistingDevice;
  final void Function(int orderId)? onOpenExistingOrder;
  final void Function(NewOrderDevice sourceDevice) onCloneDevice;
  final VoidCallback onOpenBlankNewDevice;
  final VoidCallback onCancelNewDevice;
  final void Function(NewDeviceDraft draft) onConfirmNewDevice;
  final VoidCallback onBackToCustomer;

  /// Recebe o detector de digitação do formulário de aparelho novo.
  final NewOrderFormGuard? formGuard;

  /// "Escanear etiqueta" (WORKS-166); `null` esconde o botão. A página trata
  /// os desfechos de aparelho existente; aqui só preenchimento/descarte.
  final Future<LabelScanOutcome?> Function()? onScanLabel;

  const DeviceStepSection({
    super.key,
    required this.customer,
    required this.customerDevices,
    required this.selectedDevice,
    this.highlightedApCode,
    required this.newDeviceDraft,
    required this.showNewDeviceForm,
    this.operationalAlerts,
    required this.onSelectExistingDevice,
    this.onOpenExistingOrder,
    required this.onCloneDevice,
    required this.onOpenBlankNewDevice,
    required this.onCancelNewDevice,
    required this.onConfirmNewDevice,
    required this.onBackToCustomer,
    this.formGuard,
    this.onScanLabel,
  });

  @override
  State<DeviceStepSection> createState() => _DeviceStepSectionState();
}

class _DeviceStepSectionState extends State<DeviceStepSection> {
  final _formKey = GlobalKey<FormState>();
  // Mantêm o estado dos campos quando girar a tela troca Row por Column: sem
  // isso, a escolha feita no aviso de parecidos se perderia.
  final _typeFieldKey = GlobalKey();
  final _brandFieldKey = GlobalKey();
  final _modelFieldKey = GlobalKey();
  final _typeController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _labelController = TextEditingController();
  final _serialController = TextEditingController();
  final _physicalNotesController = TextEditingController();

  Type? _selectedType;
  Brand? _selectedBrand;
  Model? _selectedModel;
  DeviceVoltage? _selectedVoltage;
  List<ColorModel> _selectedColors = [];

  /// O usuário abriu a identificação por "Adicionar identificação".
  bool _labelExpanded = false;

  /// Leitura de etiqueta que preencheu o formulário (vai na OS).
  String? _labelScanId;

  /// Campos lidos com confiança baixa (`type`, `brand`, `model`,
  /// `serialNumber`, `voltage`), destacados para revisão.
  Set<String> _lowConfidence = const {};
  bool _serialOnOtherCustomer = false;
  String? _labelTypeHint;
  bool _scanning = false;
  late final CatalogRepository _catalogRepository = context
      .read<CatalogRepository>();
  late final NewOrderCatalog _catalog = context.read<NewOrderCatalog>();
  late final List<ColorModel> _colorSuggestions = List<ColorModel>.from(
    _catalog.colors,
  );

  /// Como o formulário ficou ao carregar o rascunho. Comparar com ele evita
  /// pedir confirmação por um clone pré-preenchido que ninguém tocou.
  String _initialSnapshot = '';
  late final bool Function() _hasInputFn = _hasInput;

  @override
  void initState() {
    super.initState();
    _syncFromDraft(widget.newDeviceDraft);
    widget.formGuard?.attach(_hasInputFn);
  }

  @override
  void didUpdateWidget(covariant DeviceStepSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.newDeviceDraft != oldWidget.newDeviceDraft ||
        (widget.showNewDeviceForm && !oldWidget.showNewDeviceForm)) {
      _syncFromDraft(widget.newDeviceDraft);
    }
  }

  T _unwrapOrThrow<T>(Result<T> result) {
    switch (result) {
      case Ok(:final value):
        return value;
      case Err(:final failure):
        throw switch (failure) {
          RejectedFailure(:final message, :final code) => RequisitionException(
            message,
            code,
          ),
          _ => Exception('Falha na requisição'),
        };
    }
  }

  Future<List<Type>> _searchTypes(String query) async {
    final page = _unwrapOrThrow(await _catalogRepository.searchTypes(query));
    return page.content;
  }

  Future<Type> _createType(String name) async {
    return _unwrapOrThrow(await _catalogRepository.createType(name));
  }

  Future<List<Brand>> _searchBrands(String query) async {
    final page = _unwrapOrThrow(await _catalogRepository.searchBrands(query));
    return page.content;
  }

  Future<Brand> _createBrand(String name) async {
    return _unwrapOrThrow(await _catalogRepository.createBrand(name));
  }

  Future<List<Model>> _searchModels(String query) async {
    final brand = _selectedBrand;
    if (brand == null) return [];
    final page = _unwrapOrThrow(
      await _catalogRepository.searchModels(
        _selectedType?.idType,
        brand.idBrand,
        query,
      ),
    );
    return page.content;
  }

  Future<Model> _createModel(String name) async {
    return _unwrapOrThrow(await _catalogRepository.createModel(name));
  }

  Future<CatalogSimilarity> _findSimilar(CatalogKind kind, String name) async {
    return _unwrapOrThrow(
      await _catalogRepository.findSimilar(
        kind,
        name,
        brandId: kind == CatalogKind.model ? _selectedBrand?.idBrand : null,
      ),
    );
  }

  String? _otherTypesOf(Model model) {
    if (_selectedType == null) return null;
    if (model.inSelectedType || model.typeNames.isEmpty) return null;
    final types = model.typeNames.map((name) => name.capitalizeAllWords);
    return 'Usado em ${types.join(', ')}';
  }

  ColorModel _resolveColorModel(String name) {
    for (final item in _colorSuggestions) {
      if (item.color.toLowerCase() == name.toLowerCase()) return item;
    }
    final created = ColorModel(
      idColor: _colorSuggestions.length + 100,
      color: name,
    );
    _colorSuggestions.add(created);
    return created;
  }

  /// Estado dos campos que o usuário pode ter alterado (inclui o texto digitado
  /// nos campos de catálogo, mesmo sem escolher nenhuma opção).
  String _snapshot() => [
    _typeController.text,
    _brandController.text,
    _modelController.text,
    _selectedType?.idType,
    _selectedBrand?.idBrand,
    _selectedModel?.idModel,
    _selectedColors.map((c) => c.color).join('|'),
    _labelController.text,
    _serialController.text,
    _physicalNotesController.text,
    _selectedVoltage?.apiValue ?? '',
  ].join('\u0001');

  /// Só conta com o formulário aberto e quando difere do rascunho carregado.
  bool _hasInput() =>
      widget.showNewDeviceForm && _snapshot() != _initialSnapshot;

  void _syncFromDraft(NewDeviceDraft? draft) {
    _labelExpanded = false;
    _labelScanId = draft?.labelScanId;
    _clearScanMarks();
    if (draft == null) {
      _selectedType = null;
      _selectedBrand = null;
      _selectedModel = null;
      _selectedVoltage = null;
      _selectedColors = [];
      _typeController.clear();
      _brandController.clear();
      _modelController.clear();
      _labelController.clear();
      _serialController.clear();
      _physicalNotesController.clear();
      _initialSnapshot = _snapshot();
      return;
    }
    // O rascunho carrega os ids do catálogo, então clonar um aparelho
    // restaura seleções de verdade — não texto livre que pareceria escolhido.
    _selectedType = draft.typeId == null
        ? null
        : Type(idType: draft.typeId!, type: draft.type);
    _selectedBrand = draft.brandId == null
        ? null
        : Brand(idBrand: draft.brandId!, brand: draft.brand);
    _selectedModel = draft.modelId == null
        ? null
        : Model(idModel: draft.modelId!, model: draft.model);
    _typeController.text = draft.type;
    _brandController.text = draft.brand;
    _modelController.text = draft.model;
    _selectedColors = draft.colors.map(_resolveColorModel).toList();
    _labelController.text = draft.label;
    _serialController.text = draft.serialNumber;
    _physicalNotesController.text = draft.physicalNotes;
    _selectedVoltage = draft.voltage;
    _initialSnapshot = _snapshot();
  }

  @override
  void dispose() {
    widget.formGuard?.detach(_hasInputFn);
    _typeController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _labelController.dispose();
    _serialController.dispose();
    _physicalNotesController.dispose();
    super.dispose();
  }

  void _submitNewDevice() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Tipo, marca e modelo só entram no rascunho quando foram escolhidos (ou
    // criados) no catálogo. Texto digitado sem seleção é recusado pelos
    // validators, então os três estão preenchidos aqui.
    final type = _selectedType;
    final brand = _selectedBrand;
    final model = _selectedModel;
    if (type == null || brand == null || model == null) return;
    final draft = NewDeviceDraft(
      typeId: type.idType,
      brandId: brand.idBrand,
      modelId: model.idModel,
      type: type.type,
      brand: brand.brand,
      model: model.model,
      colors: _selectedColors.map((c) => c.color).toList(),
      label: _labelController.text.trim(),
      serialNumber: _serialController.text.trim(),
      physicalNotes: _physicalNotesController.text.trim(),
      voltage: _selectedVoltage,
      clonedFromExisting: widget.newDeviceDraft?.clonedFromExisting ?? false,
      sourceApCode: widget.newDeviceDraft?.sourceApCode,
      labelScanId: _labelScanId,
    );
    widget.onConfirmNewDevice(draft);
  }

  void _clearScanMarks() {
    _lowConfidence = const {};
    _serialOnOtherCustomer = false;
    _labelTypeHint = null;
  }

  Future<void> _scanLabel() async {
    final scan = widget.onScanLabel;
    if (scan == null || _scanning) return;
    setState(() => _scanning = true);
    try {
      final outcome = await scan();
      if (!mounted) return;
      switch (outcome) {
        case LabelScanFill(:final result):
          setState(() => _applyScan(result));
        case LabelScanDiscarded():
          // Mantém o rascunho digitado; só a leitura é descartada.
          setState(() {
            _labelScanId = null;
            _clearScanMarks();
          });
        case LabelScanUseExisting() || LabelScanPatchedExisting() || null:
          break;
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  /// Preenche com a leitura: item do catálogo quando houve match exato;
  /// senão o texto lido vira consulta (marca/modelo) ou dica (tipo).
  /// O preenchimento programático não dispara busca (WORKS-164).
  void _applyScan(LabelScanResult result) {
    final suggestion = result.suggestion;
    final extracted = result.extracted;
    _labelScanId = result.scanId;
    _serialOnOtherCustomer = result.serialOnOtherCustomer;
    _lowConfidence = {
      if (extracted.labelType.isLowConfidence && !suggestion.type.matched)
        'type',
      if (extracted.brand.isLowConfidence) 'brand',
      if (extracted.model.isLowConfidence) 'model',
      if (extracted.serialNumber.isLowConfidence) 'serialNumber',
      if (extracted.voltage.isLowConfidence) 'voltage',
    };

    final type = suggestion.type;
    if (type.matched) {
      _selectedType = Type(idType: type.id!, type: type.value!);
      _typeController.text = type.value!.capitalizeAllWords;
      _labelTypeHint = null;
    } else if (extracted.labelType.text case final hint?) {
      _selectedType = null;
      _typeController.clear();
      _labelTypeHint = hint;
    }

    final brand = suggestion.brand;
    if (brand.matched) {
      if (_selectedBrand?.idBrand != brand.id) _selectedModel = null;
      _selectedBrand = Brand(idBrand: brand.id!, brand: brand.value!);
      _brandController.text = brand.value!.capitalizeAllWords;
    } else if (extracted.brand.text case final text?) {
      _selectedBrand = null;
      _selectedModel = null;
      _brandController.text = text;
      _modelController.clear();
    }

    final model = suggestion.model;
    if (model.matched && brand.matched && _selectedBrand != null) {
      _selectedModel = Model(idModel: model.id!, model: model.value!);
      _modelController.text = model.value!.capitalizeAllWords;
    } else if (extracted.model.text case final text?) {
      _selectedModel = null;
      _modelController.text = text;
    }

    final voltage =
        suggestion.voltage ??
        DeviceVoltage.fromApiValue(extracted.voltage.text);
    if (voltage != null) _selectedVoltage = voltage;
    final serial = suggestion.serialNumber?.trim().isNotEmpty == true
        ? suggestion.serialNumber!.trim()
        : extracted.serialNumber.text;
    if (serial != null) _serialController.text = serial;
  }

  /// Destaca o campo lido com confiança baixa, sem bloquear o salvamento.
  Widget _reviewable(String key, Widget field) {
    if (!_lowConfidence.contains(key)) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(WsRadius.md),
            border: Border.all(color: WsColors.warning, width: 2),
          ),
          child: Padding(padding: const EdgeInsets.all(4), child: field),
        ),
        Semantics(
          identifier: 'labelScan.lowConfidence.$key',
          child: Row(
            spacing: 4,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: WsColors.warningText,
              ),
              Expanded(
                child: Text(
                  'Confira: leitura da etiqueta com baixa confiança',
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.warningText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _scanLabelButton() {
    return Semantics(
      identifier: 'newOrder.scanLabel',
      child: OutlinedButton.icon(
        onPressed: _scanning ? null : () => unawaited(_scanLabel()),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
        icon: _scanning
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.document_scanner_outlined),
        label: const Text('Escanear etiqueta'),
      ),
    );
  }

  Widget _serialOnOtherCustomerWarning() {
    return Semantics(
      identifier: 'labelScan.serialOnOtherCustomerWarning',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: WsColors.warningTint,
          borderRadius: BorderRadius.circular(WsRadius.md),
          border: Border.all(color: WsColors.warningBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Icon(
              Icons.info_outline,
              size: 18,
              color: WsColors.warningText,
            ),
            Expanded(
              child: Text(
                'Este número de série já está cadastrado para outro cliente. '
                'Confira antes de salvar.',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.warningText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// O cliente já tem um aparelho com o mesmo tipo, marca e modelo
  /// selecionados — só aí a identificação é necessária para diferenciá-los.
  NewOrderDevice? get _identicalDevice {
    final type = _selectedType;
    final brand = _selectedBrand;
    final model = _selectedModel;
    if (type == null || brand == null || model == null) return null;
    for (final device in widget.customerDevices) {
      if (device.typeId == type.idType &&
          device.brandId == brand.idBrand &&
          device.modelId == model.idModel) {
        return device;
      }
    }
    return null;
  }

  static ButtonStyle _outlinedCompactStyle() => OutlinedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    iconSize: 16,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
  );

  static ButtonStyle _filledCompactStyle() => FilledButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    iconSize: 16,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
  );

  static ButtonStyle _mobileFilledStyle() => FilledButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    minimumSize: const Size.fromHeight(44),
    iconSize: 18,
    textStyle: WsTextStyles.bodyMd.copyWith(fontWeight: FontWeight.w500),
  );

  @override
  Widget build(BuildContext context) {
    final isCloned = widget.newDeviceDraft?.clonedFromExisting ?? false;
    final identicalDevice = _identicalDevice;
    // Identificação só é pedida para diferenciar aparelhos iguais do mesmo
    // cliente (clone ou mesmo tipo/marca/modelo); nos demais casos fica
    // escondida atrás de "Adicionar identificação".
    final labelRequired = isCloned || identicalDevice != null;
    final showLabel =
        labelRequired ||
        _labelExpanded ||
        _labelController.text.trim().isNotEmpty;
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 800;

    final titleWidget = Semantics(
      identifier: 'newOrder.selectedCustomer',
      label: 'Aparelho de ${widget.customer.name}',
      excludeSemantics: true,
      child: Text(
        widget.showNewDeviceForm
            ? 'Cadastrar novo aparelho'
            : 'Aparelho de ${widget.customer.name}',
        style: WsTextStyles.headlineMd.copyWith(color: WsColors.textPrimary),
      ),
    );
    final subtitleWidget = widget.showNewDeviceForm
        ? Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Informe as características do equipamento de ',
                ),
                TextSpan(
                  text: widget.customer.name,
                  style: const TextStyle(
                    color: WsColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          )
        : Text(
            'Selecione um equipamento já cadastrado ou cadastre um novo aparelho.',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          );

    final header = LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = isMobile || constraints.maxWidth < 560;
        final headerTexts = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [titleWidget, subtitleWidget],
        );
        final backButton = Semantics(
          identifier: 'newOrder.backToStep1',
          button: true,
          child: OutlinedButton.icon(
            onPressed: widget.onBackToCustomer,
            style: _outlinedCompactStyle().touchSafe(context),
            icon: const Icon(Symbols.arrow_back, size: 16),
            label: const Text('Trocar cliente'),
          ),
        );
        final openDeviceButton = Semantics(
          identifier: 'newOrder.openNewDeviceForm',
          button: true,
          child: FilledButton.icon(
            onPressed: widget.onOpenBlankNewDevice,
            style: isMobile ? _mobileFilledStyle() : _filledCompactStyle(),
            icon: const Icon(Symbols.add, size: 18),
            label: const Text('Cadastrar novo aparelho'),
          ),
        );
        if (isMobile) {
          if (widget.showNewDeviceForm) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                titleWidget,
                subtitleWidget,
                Align(alignment: Alignment.centerLeft, child: backButton),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Expanded(child: titleWidget),
                  backButton,
                ],
              ),
              subtitleWidget,
              openDeviceButton,
            ],
          );
        }
        final actions = Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            backButton,
            if (!widget.showNewDeviceForm) openDeviceButton,
          ],
        );
        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [headerTexts, actions],
          );
        }
        return Row(
          spacing: 16,
          children: [
            Expanded(child: headerTexts),
            actions,
          ],
        );
      },
    );

    if (isMobile && !widget.showNewDeviceForm) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          WsCard(padding: const EdgeInsets.all(16), child: header),
          if (widget.customerDevices.isEmpty)
            _EmptyDevicesNotice(onAddNew: widget.onOpenBlankNewDevice)
          else
            Column(
              spacing: 14,
              children: widget.customerDevices
                  .map(
                    (device) => NewOrderDeviceCard(
                      device: device,
                      isSelected:
                          widget.selectedDevice?.apCode == device.apCode,
                      isHighlighted: widget.highlightedApCode == device.apCode,
                      onSelect: () => widget.onSelectExistingDevice(device),
                      onOpenExistingOrder: widget.onOpenExistingOrder,
                      onClone: () => widget.onCloneDevice(device),
                    ),
                  )
                  .toList(),
            ),
        ],
      );
    }

    return WsCard(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: isMobile ? 16 : 20,
        children: [
          header,
          if (!widget.showNewDeviceForm) ...[
            if (widget.customerDevices.isEmpty)
              _EmptyDevicesNotice(onAddNew: widget.onOpenBlankNewDevice)
            else
              Column(
                spacing: 16,
                children: widget.customerDevices
                    .map(
                      (device) => NewOrderDeviceCard(
                        device: device,
                        isSelected:
                            widget.selectedDevice?.apCode == device.apCode,
                        isHighlighted:
                            widget.highlightedApCode == device.apCode,
                        onSelect: () => widget.onSelectExistingDevice(device),
                        onOpenExistingOrder: widget.onOpenExistingOrder,
                        onClone: () => widget.onCloneDevice(device),
                      ),
                    )
                    .toList(),
              ),
          ] else ...[
            if (widget.onScanLabel != null) _scanLabelButton(),
            if (isCloned)
              _ClonedDeviceNoticeBanner(
                sourceApCode: widget.newDeviceDraft?.sourceApCode ?? '',
              ),
            if (_serialOnOtherCustomer) _serialOnOtherCustomerWarning(),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = isMobile || constraints.maxWidth < 620;
                      final typeField =
                          TypeBrandModelAutocompleteFormField<Type>(
                            key: _typeFieldKey,
                            semanticsIdentifier: 'newOrder.newDeviceType',
                            selectedItem: _selectedType,
                            controller: _typeController,
                            headerLabelText: 'Tipo do Aparelho *',
                            hintText: 'Buscar ou criar tipo...',
                            searchFn: _searchTypes,
                            createFn: _createType,
                            getName: (item) => item.type,
                            getId: (item) => item.idType,
                            labelTypeHint: _labelTypeHint,
                            onAccept: (type) {
                              setState(() {
                                _selectedType = type;
                                _labelTypeHint = null;
                              });
                            },
                            onClear: () {
                              setState(() => _selectedType = null);
                            },
                            fieldValidator: (_) => _selectedType == null
                                ? 'Selecione um tipo de aparelho'
                                : null,
                            createLabel: 'Criar novo tipo',
                            createSuccessMessage: 'Tipo criado com sucesso',
                            duplicateCheck: CatalogDuplicateCheck(
                              kind: CatalogKind.type,
                              dialogSemanticsPrefix: 'newOrder.similarDialog',
                              findSimilar: (name) =>
                                  _findSimilar(CatalogKind.type, name),
                              fromMatch: (match) =>
                                  Type(idType: match.id, type: match.name),
                            ),
                          );
                      final brandField =
                          TypeBrandModelAutocompleteFormField<Brand>(
                            key: _brandFieldKey,
                            semanticsIdentifier: 'newOrder.newDeviceBrand',
                            selectedItem: _selectedBrand,
                            controller: _brandController,
                            headerLabelText: 'Marca *',
                            hintText: 'Buscar ou criar marca...',
                            searchFn: _searchBrands,
                            createFn: _createBrand,
                            getName: (item) => item.brand,
                            getId: (item) => item.idBrand,
                            onAccept: (brand) {
                              setState(() {
                                _selectedBrand = brand;
                                _selectedModel = null;
                              });
                              _modelController.clear();
                            },
                            onClear: () {
                              setState(() {
                                _selectedBrand = null;
                                _selectedModel = null;
                              });
                              _modelController.clear();
                            },
                            fieldValidator: (_) => _selectedBrand == null
                                ? 'Selecione uma marca'
                                : null,
                            createLabel: 'Criar nova marca',
                            createSuccessMessage: 'Marca criada com sucesso',
                            duplicateCheck: CatalogDuplicateCheck(
                              kind: CatalogKind.brand,
                              dialogSemanticsPrefix: 'newOrder.similarDialog',
                              findSimilar: (name) =>
                                  _findSimilar(CatalogKind.brand, name),
                              fromMatch: (match) =>
                                  Brand(idBrand: match.id, brand: match.name),
                            ),
                            quickOption: const CatalogQuickOption(
                              label: 'Sem marca',
                              name: 'sem marca',
                              semanticsIdentifier: 'newOrder.noBrand',
                            ),
                          );
                      final modelField =
                          TypeBrandModelAutocompleteFormField<Model>(
                            key: _modelFieldKey,
                            semanticsIdentifier: 'newOrder.newDeviceModel',
                            selectedItem: _selectedModel,
                            controller: _modelController,
                            headerLabelText: 'Modelo *',
                            hintText: 'Buscar ou criar modelo...',
                            enabled: _selectedBrand != null,
                            searchFn: _searchModels,
                            createFn: _createModel,
                            getName: (item) => item.model,
                            getId: (item) => item.idModel,
                            onAccept: (model) {
                              setState(() => _selectedModel = model);
                            },
                            onClear: () {
                              setState(() => _selectedModel = null);
                            },
                            fieldValidator: (_) => _selectedModel == null
                                ? 'Selecione um modelo'
                                : null,
                            createLabel: 'Criar novo modelo',
                            createSuccessMessage: 'Modelo criado com sucesso',
                            duplicateCheck: CatalogDuplicateCheck(
                              kind: CatalogKind.model,
                              dialogSemanticsPrefix: 'newOrder.similarDialog',
                              findSimilar: (name) =>
                                  _findSimilar(CatalogKind.model, name),
                              fromMatch: (match) =>
                                  Model(idModel: match.id, model: match.name),
                            ),
                            quickOption: const CatalogQuickOption(
                              label: 'Sem modelo',
                              name: 's/modelo',
                              semanticsIdentifier: 'newOrder.noModel',
                            ),
                            getDetail: _otherTypesOf,
                            parentKey: _selectedBrand?.idBrand,
                          );

                      final colorField = MultiSelectColorField(
                        semanticsIdentifier: 'newOrder.newDeviceColors',
                        headerLabelText:
                            'Cores do Aparelho * (múltipla seleção)',
                        hintText: 'Adicionar cor...',
                        suggestions: _colorSuggestions,
                        selectedColors: _selectedColors,
                        getSemanticsKey: (color) =>
                            CatalogNameKey.of(color.color),
                        onCreateColor: (name) async {
                          final created = _resolveColorModel(name.trim());
                          return created;
                        },
                        onColorAdded: (color) {
                          if (_selectedColors.any(
                            (c) =>
                                c.color.toLowerCase() ==
                                color.color.toLowerCase(),
                          )) {
                            return;
                          }
                          setState(() => _selectedColors.add(color));
                        },
                        onColorRemoved: (color) {
                          setState(() {
                            _selectedColors.removeWhere(
                              (c) =>
                                  c.color.toLowerCase() ==
                                  color.color.toLowerCase(),
                            );
                          });
                        },
                        fieldValidator: (colors) {
                          if (colors.isEmpty) {
                            return 'Selecione ao menos uma cor';
                          }
                          return null;
                        },
                      );
                      final voltageField = DeviceVoltageField(
                        semanticsIdentifier: 'newOrder.newDeviceVoltage',
                        value: _selectedVoltage,
                        onChanged: (voltage) =>
                            setState(() => _selectedVoltage = voltage),
                      );
                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 16,
                          children: [
                            _reviewable('type', typeField),
                            _reviewable('brand', brandField),
                            _reviewable('model', modelField),
                            colorField,
                            _reviewable('voltage', voltageField),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 16,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 16,
                            children: [
                              Expanded(child: _reviewable('type', typeField)),
                              Expanded(child: _reviewable('brand', brandField)),
                            ],
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 16,
                            children: [
                              Expanded(child: _reviewable('model', modelField)),
                              Expanded(child: colorField),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = isMobile || constraints.maxWidth < 620;
                      final labelField = CustomTextField(
                        semanticsIdentifier: 'newOrder.newDeviceLabel',
                        controller: _labelController,
                        headerLabel: labelRequired
                            ? 'Identificação / Etiqueta (diferencie este aparelho) *'
                            : 'Identificação / Etiqueta (opcional)',
                        hintText: identicalDevice != null && !isCloned
                            ? 'Já existe ${identicalDevice.apCode} igual. Ex: Fita azul no cabo'
                            : 'Ex: Fita azul no cabo / Equipe 03',
                        validator: (v) =>
                            labelRequired && (v == null || v.trim().isEmpty)
                            ? 'Informe uma identificação para diferenciar os aparelhos iguais'
                            : null,
                      );
                      final serialField = _reviewable(
                        'serialNumber',
                        CustomTextField(
                          semanticsIdentifier: 'newOrder.newDeviceSerial',
                          controller: _serialController,
                          headerLabel: 'Número de Série (opcional)',
                          hintText: 'Ex.: SN-88420192',
                        ),
                      );
                      final voltageField = _reviewable(
                        'voltage',
                        DeviceVoltageField(
                          semanticsIdentifier: 'newOrder.newDeviceVoltage',
                          value: _selectedVoltage,
                          onChanged: (voltage) =>
                              setState(() => _selectedVoltage = voltage),
                        ),
                      );
                      final addLabelButton = Align(
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          identifier: 'newOrder.addDeviceLabel',
                          button: true,
                          child: TextButton.icon(
                            onPressed: () =>
                                setState(() => _labelExpanded = true),
                            icon: const Icon(Symbols.label, size: 18),
                            label: const Text('Adicionar identificação'),
                          ),
                        ),
                      );

                      if (!showLabel) {
                        if (isCompact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 4,
                            children: [serialField, addLabelButton],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 4,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 16,
                              children: [
                                Expanded(child: serialField),
                                Expanded(child: voltageField),
                              ],
                            ),
                            addLabelButton,
                          ],
                        );
                      }
                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 16,
                          children: [serialField, labelField],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 16,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 16,
                            children: [
                              Expanded(child: serialField),
                              Expanded(child: voltageField),
                            ],
                          ),
                          labelField,
                        ],
                      );
                    },
                  ),
                  CustomTextField(
                    semanticsIdentifier: 'newOrder.newDeviceNotes',
                    controller: _physicalNotesController,
                    headerLabel: 'Observações físicas / estado da carcaça',
                    hintText:
                        'Riscos, trincados, parafusos faltando, marcas de uso...',
                    maxLines: 2,
                  ),
                  Container(
                    padding: const EdgeInsets.only(top: 16),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: WsColors.border)),
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final outlinedStyle = isMobile
                            ? OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                textStyle: WsTextStyles.bodyMd.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              )
                            : _outlinedCompactStyle().copyWith(
                                padding: const WidgetStatePropertyAll(
                                  EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              );
                        final filledStyle = isMobile
                            ? _mobileFilledStyle()
                            : _filledCompactStyle().copyWith(
                                padding: const WidgetStatePropertyAll(
                                  EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                ),
                              );
                        final buttons = [
                          Semantics(
                            identifier: 'newOrder.cancelNewDevice',
                            button: true,
                            child: OutlinedButton(
                              onPressed: widget.onCancelNewDevice,
                              style: outlinedStyle,
                              child: const Text('Voltar à lista'),
                            ),
                          ),
                          Semantics(
                            identifier: 'newOrder.confirmNewDevice',
                            button: true,
                            child: FilledButton(
                              onPressed: _submitNewDevice,
                              style: filledStyle,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 8,
                                children: [
                                  Flexible(
                                    child: Text('Usar novo aparelho e avançar'),
                                  ),
                                  Icon(Symbols.arrow_forward, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ];
                        if (isMobile || constraints.maxWidth < 460) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 10,
                            children: buttons,
                          );
                        }
                        return Row(
                          children: [
                            buttons.first,
                            const Spacer(),
                            buttons.last,
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class NewOrderDeviceCard extends StatelessWidget {
  final NewOrderDevice device;
  final bool isSelected;
  final bool isHighlighted;
  final VoidCallback onSelect;
  final void Function(int orderId)? onOpenExistingOrder;
  final VoidCallback onClone;

  const NewOrderDeviceCard({
    super.key,
    required this.device,
    required this.isSelected,
    this.isHighlighted = false,
    required this.onSelect,
    this.onOpenExistingOrder,
    required this.onClone,
  });

  static ButtonStyle _outlinedCompactStyle() => OutlinedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    iconSize: 16,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
  );

  static ButtonStyle _filledCompactStyle() => FilledButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    iconSize: 16,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
  );

  static ButtonStyle _tintedCompactStyle() => OutlinedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    iconSize: 16,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
    backgroundColor: WsColors.primaryTint,
    foregroundColor: WsColors.primary,
    side: BorderSide(color: WsColors.primary.withValues(alpha: 0.30)),
  );

  static ButtonStyle _mobileOutlinedStyle() => OutlinedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    minimumSize: const Size.fromHeight(44),
    iconSize: 16,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
  );

  static ButtonStyle _mobileTintedStyle() => OutlinedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    minimumSize: const Size.fromHeight(44),
    iconSize: 16,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
    backgroundColor: WsColors.primaryTint,
    foregroundColor: WsColors.primary,
    side: BorderSide(color: WsColors.primary.withValues(alpha: 0.30)),
  );

  static ButtonStyle _mobileFilledStyle() => FilledButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    minimumSize: const Size.fromHeight(44),
    iconSize: 16,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
  );

  IconData _deviceIcon(String type) {
    final normalized = type.toLowerCase();
    if (normalized.contains('celular') || normalized.contains('smartphone')) {
      return Symbols.smartphone;
    }
    if (normalized.contains('notebook') || normalized.contains('laptop')) {
      return Symbols.laptop_mac;
    }
    if (normalized.contains('monitor') ||
        normalized.contains('televisor') ||
        normalized.contains('tv')) {
      return Symbols.tv;
    }
    return Symbols.devices_other;
  }

  @override
  Widget build(BuildContext context) {
    final blocked = device.isBlockedForNewOrder;
    final openOrderId = device.openOrderId ?? device.lastOrder?.orderId;
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 800;
    final isNarrow = isMobile || width < 640;
    final highlighted = isHighlighted || isSelected;

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: highlighted && !blocked
                ? WsColors.primaryTint
                : WsColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(WsRadius.sm),
            border: Border.all(
              color: highlighted && !blocked
                  ? WsColors.primary.withValues(alpha: 0.20)
                  : WsColors.border,
            ),
          ),
          child: Icon(
            _deviceIcon(device.type),
            size: 20,
            color: highlighted && !blocked
                ? WsColors.primary
                : WsColors.textSecondary,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  WsDeviceCodeBadge(code: device.apCode),
                  Text(
                    device.typeBrandModel,
                    style: WsTextStyles.titleSm.copyWith(
                      color: blocked && device.disposed
                          ? WsColors.textSecondary
                          : WsColors.textPrimary,
                    ),
                  ),
                  if (isHighlighted && !blocked)
                    const _InfoPill(
                      icon: Symbols.search,
                      label: 'Encontrado pela busca',
                      background: WsColors.primaryTint,
                      foreground: WsColors.primary,
                    ),
                ],
              ),
              _DeviceMetadata(device: device, muted: device.disposed),
            ],
          ),
        ),
      ],
    );

    final statusPills = Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (device.hasOpenOrder)
          _DotPill(
            label: openOrderId != null
                ? 'Na oficina · ${newOrderOrderCode(openOrderId)}'
                : 'Na oficina',
            background: WsColors.warningTint,
            foreground: WsColors.warning,
          )
        else if (device.disposed)
          const WsStatusBadge(status: StatusEnum.disposed)
        else
          const _DotPill(
            label: 'Disponível para nova OS',
            background: WsColors.successTint,
            foreground: WsColors.success,
          ),
        if (device.isOriginWithinWarranty && !device.disposed)
          const WsWarrantyBadge(),
      ],
    );

    final label = device.label.trim();
    final hasLabel = label.isNotEmpty;

    final actions = <Widget>[
      if (blocked) ...[
        if (device.hasOpenOrder && openOrderId != null)
          Semantics(
            identifier: 'newOrder.openExistingOrder.${device.apCode}',
            button: true,
            child: OutlinedButton.icon(
              onPressed: () => onOpenExistingOrder?.call(openOrderId),
              style: isMobile
                  ? _mobileOutlinedStyle()
                  : _outlinedCompactStyle(),
              icon: const Icon(Symbols.open_in_new, size: 16),
              label: Text('Ver ${newOrderOrderCode(openOrderId)}'),
            ),
          ),
        Semantics(
          identifier: 'newOrder.cloneDevice.${device.apCode}',
          button: true,
          child: OutlinedButton.icon(
            onPressed: onClone,
            style: isMobile ? _mobileTintedStyle() : _tintedCompactStyle(),
            icon: const Icon(Symbols.content_copy, size: 16),
            label: const Text('Clonar Aparelho'),
          ),
        ),
      ] else ...[
        Semantics(
          identifier: 'newOrder.cloneDevice.${device.apCode}',
          button: true,
          child: OutlinedButton.icon(
            onPressed: onClone,
            style: isMobile ? _mobileTintedStyle() : _tintedCompactStyle(),
            icon: const Icon(Symbols.content_copy, size: 16),
            label: const Text('Clonar Aparelho'),
          ),
        ),
        Semantics(
          identifier: 'newOrder.selectDevice.${device.apCode}',
          button: true,
          child: FilledButton(
            onPressed: onSelect,
            style: isMobile ? _mobileFilledStyle() : _filledCompactStyle(),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Flexible(child: Text('Selecionar aparelho')),
                Icon(Symbols.arrow_forward, size: 16),
              ],
            ),
          ),
        ),
      ],
    ];

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (isNarrow) ...[
          header,
          statusPills,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: 16,
            children: [
              Expanded(child: header),
              statusPills,
            ],
          ),
        if (hasLabel)
          Row(
            spacing: 6,
            children: [
              const Icon(Symbols.label, size: 15, color: WsColors.textMuted),
              Expanded(
                child: Text(
                  'Identificação: $label',
                  style: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WsColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        if (device.lastOrder case final last?)
          _LastOrderStrip(device: device, lastOrder: last),
        if (device.hasOpenOrder)
          _CalloutNotice(
            icon: Symbols.info,
            text:
                'Este aparelho já possui uma OS em aberto. Abra a OS existente ou use "Clonar Aparelho" se for outro equipamento igual.',
            background: WsColors.warningTint,
            border: WsColors.warning.withValues(alpha: 0.20),
            foreground: WsColors.warning,
          )
        else if (device.disposed)
          const _CalloutNotice(
            icon: Symbols.block,
            text:
                'Aparelho descartado não pode receber nova OS. Use "Clonar Aparelho" se for outro equipamento igual.',
            background: WsColors.surfaceContainerLow,
            border: WsColors.border,
            foreground: WsColors.textSecondary,
          ),
        if (isMobile)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: actions,
          )
        else
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: actions,
            ),
          ),
      ],
    );

    return WsCard(
      padding: EdgeInsets.all(isMobile ? 16 : (isNarrow ? 16 : 20)),
      borderColor: highlighted && !blocked ? WsColors.primary : WsColors.border,
      onTap: blocked ? null : onSelect,
      semanticsIdentifier: 'newOrder.deviceCard.${device.apCode}',
      child: device.disposed ? Opacity(opacity: 0.78, child: content) : content,
    );
  }
}

class _DeviceMetadata extends StatelessWidget {
  final NewOrderDevice device;
  final bool muted;

  const _DeviceMetadata({required this.device, required this.muted});

  @override
  Widget build(BuildContext context) {
    final serial = device.serialNumber?.trim() ?? '';
    final notes = device.physicalNotes.trim();
    final colorStyle = WsTextStyles.bodySm.copyWith(
      color: muted ? WsColors.textSecondary : WsColors.textMuted,
    );
    final dot = Text('•', style: colorStyle);
    final hasColors = device.colors.isNotEmpty;
    final hasSerial = serial.isNotEmpty;
    final hasNotes = notes.isNotEmpty;

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final color in device.colors)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: WsColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(WsRadius.xs),
              border: Border.all(color: WsColors.border),
            ),
            child: Text(
              color,
              style: WsTextStyles.labelMd.copyWith(
                fontWeight: FontWeight.w500,
                color: muted ? WsColors.textSecondary : WsColors.textPrimary,
              ),
            ),
          ),
        if (hasColors && (hasSerial || hasNotes)) dot,
        if (hasSerial)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Nº de série: ',
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
                TextSpan(
                  text: serial,
                  style: WsTextStyles.bodySm.copyWith(
                    fontFamily: WsFonts.mono,
                    color: muted
                        ? WsColors.textSecondary
                        : WsColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        if (hasSerial && hasNotes) dot,
        if (hasNotes)
          Text(
            'Carcaça: $notes',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
      ],
    );
  }
}

class _LastOrderStrip extends StatelessWidget {
  final NewOrderDevice device;
  final NewOrderLastOrder lastOrder;

  const _LastOrderStrip({required this.device, required this.lastOrder});

  @override
  Widget build(BuildContext context) {
    final isClosed =
        lastOrder.status == StatusEnum.delivered ||
        lastOrder.status == StatusEnum.disposed;
    final dateLabel = isClosed && lastOrder.departureDate != null
        ? 'Saída ${newOrderShortDateTime(lastOrder.departureDate!)}'
        : 'Entrada ${newOrderShortDateTime(lastOrder.entryDate)}';
    final showValue = lastOrder.totalValue.isPositive;

    final left = Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'Última OS:',
          style: WsTextStyles.bodySm.copyWith(
            fontWeight: FontWeight.w500,
            color: WsColors.textMuted,
          ),
        ),
        Text(
          newOrderOrderCode(lastOrder.orderId),
          style: WsTextStyles.monoMd.copyWith(
            fontWeight: FontWeight.w600,
            color: device.disposed
                ? WsColors.textSecondary
                : WsColors.textPrimary,
          ),
        ),
        WsStatusBadge(
          status: lastOrder.status,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        ),
        Text(
          lastOrder.serviceSummary,
          style: WsTextStyles.bodySm.copyWith(
            color: device.disposed
                ? WsColors.textSecondary
                : WsColors.textPrimary,
          ),
        ),
      ],
    );
    final right = Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          dateLabel,
          style: WsTextStyles.monoSm.copyWith(color: WsColors.textMuted),
        ),
        if (showValue)
          Text(
            lastOrder.totalValue.toBrCurrency,
            style: WsTextStyles.monoMd.copyWith(
              fontWeight: FontWeight.w600,
              color: WsColors.textPrimary,
            ),
          ),
      ],
    );

    return Semantics(
      identifier: 'newOrder.device.${device.apCode}.lastOrder',
      container: true,
      child: Container(
        decoration: BoxDecoration(
          color: WsColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 560) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [left, right],
              );
            }
            return Row(
              spacing: 16,
              children: [
                Expanded(child: left),
                right,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  const _InfoPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 13, color: foreground),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _DotPill extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _DotPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalloutNotice extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color background;
  final Color border;
  final Color foreground;

  const _CalloutNotice({
    required this.icon,
    required this.text,
    required this.background,
    required this.border,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: foreground),
          ),
          Expanded(
            child: Text(
              text,
              style: WsTextStyles.bodySm.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClonedDeviceNoticeBanner extends StatelessWidget {
  final String sourceApCode;

  const _ClonedDeviceNoticeBanner({required this.sourceApCode});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: WsColors.warningTint,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Symbols.warning, size: 16, color: WsColors.warning),
          ),
          Expanded(
            child: Text(
              'Cadastro de NOVO aparelho físico baseado em $sourceApCode: '
              'esta ação cria um novo aparelho no sistema (com novo código AP-XXXX), '
              'além da nova OS. Preencha etiqueta e número de série para diferenciá-lo.',
              style: WsTextStyles.bodySm.copyWith(
                color: WsColors.warning,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDevicesNotice extends StatelessWidget {
  final VoidCallback onAddNew;

  const _EmptyDevicesNotice({required this.onAddNew});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 800;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 24 : 32),
      decoration: BoxDecoration(
        color: isMobile
            ? WsColors.surface
            : WsColors.surfaceContainerLow.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: isMobile
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        spacing: 12,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: WsColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: WsColors.border),
              ),
              child: const Icon(
                Symbols.devices,
                size: 20,
                color: WsColors.textMuted,
              ),
            ),
          ),
          Text(
            'Este cliente ainda não possui aparelhos físicos cadastrados.',
            textAlign: TextAlign.center,
            style: WsTextStyles.bodyMd.copyWith(
              fontWeight: FontWeight.w500,
              color: WsColors.textPrimary,
            ),
          ),
          Semantics(
            identifier: 'newOrder.emptyAddDevice',
            button: true,
            child: FilledButton.icon(
              onPressed: onAddNew,
              style: FilledButton.styleFrom(
                minimumSize: isMobile ? const Size.fromHeight(44) : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                textStyle: isMobile
                    ? WsTextStyles.bodyMd.copyWith(fontWeight: FontWeight.w500)
                    : WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
                iconSize: isMobile ? 18 : 16,
              ),
              icon: Icon(Symbols.add, size: isMobile ? 18 : 16),
              label: const Text('Cadastrar primeiro aparelho'),
            ),
          ),
        ],
      ),
    );
  }
}
