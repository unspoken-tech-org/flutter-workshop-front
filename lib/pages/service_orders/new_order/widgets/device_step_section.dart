import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/exceptions/requisition_exception.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/models/types_brands_models/types_brands_models.dart';
import 'package:flutter_workshop_front/widgets/form_fields/multi_select_color_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/type_brand_model_autocomplete_form_field.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_form_guard.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';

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
  List<ColorModel> _selectedColors = [];

  /// O usuário abriu a identificação por "Adicionar identificação".
  bool _labelExpanded = false;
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
    if (_selectedType == null) return [];
    final page = _unwrapOrThrow(await _catalogRepository.searchBrands(query));
    return page.content;
  }

  Future<Brand> _createBrand(String name) async {
    return _unwrapOrThrow(await _catalogRepository.createBrand(name));
  }

  Future<List<Model>> _searchModels(String query) async {
    if (_selectedType == null || _selectedBrand == null) return [];
    final page = _unwrapOrThrow(
      await _catalogRepository.searchModels(
        _selectedType!.idType,
        _selectedBrand!.idBrand,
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
  ].join('\u0001');

  /// Só conta com o formulário aberto e quando difere do rascunho carregado.
  bool _hasInput() =>
      widget.showNewDeviceForm && _snapshot() != _initialSnapshot;

  void _syncFromDraft(NewDeviceDraft? draft) {
    _labelExpanded = false;
    if (draft == null) {
      _selectedType = null;
      _selectedBrand = null;
      _selectedModel = null;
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
      clonedFromExisting: widget.newDeviceDraft?.clonedFromExisting ?? false,
      sourceApCode: widget.newDeviceDraft?.sourceApCode,
    );
    widget.onConfirmNewDevice(draft);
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
    final isNarrow = MediaQuery.sizeOf(context).width < 520;

    return WsCard(
      padding: EdgeInsets.all(isNarrow ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 560;
              final header = Row(
                spacing: 8,
                children: [
                  const Icon(
                    Icons.devices_other_outlined,
                    color: WsColors.primaryDark,
                  ),
                  Expanded(
                    child: Semantics(
                      identifier: 'newOrder.selectedCustomer',
                      label: 'Passo 2 — Aparelho de ${widget.customer.name}',
                      excludeSemantics: true,
                      child: Text(
                        'Passo 2 — Aparelho de ${widget.customer.name}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              );
              final actions = Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Semantics(
                    identifier: 'newOrder.backToStep1',
                    child: TextButton.icon(
                      onPressed: widget.onBackToCustomer,
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('Trocar cliente'),
                    ),
                  ),
                  if (!widget.showNewDeviceForm)
                    Semantics(
                      identifier: 'newOrder.openNewDeviceForm',
                      child: FilledButton.icon(
                        onPressed: widget.onOpenBlankNewDevice,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Cadastrar novo aparelho'),
                      ),
                    ),
                ],
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [header, actions],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: header),
                  actions,
                ],
              );
            },
          ),
          if (!widget.showNewDeviceForm) ...[
            if (widget.customerDevices.isEmpty)
              _EmptyDevicesNotice(onAddNew: widget.onOpenBlankNewDevice)
            else
              Column(
                spacing: 12,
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
            if (isCloned)
              _ClonedDeviceNoticeBanner(
                sourceApCode: widget.newDeviceDraft?.sourceApCode ?? '',
              ),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 560;
                      final typeField =
                          TypeBrandModelAutocompleteFormField<Type>(
                            key: _typeFieldKey,
                            semanticsIdentifier: 'newOrder.newDeviceType',
                            selectedItem: _selectedType,
                            controller: _typeController,
                            headerLabelText: 'Tipo do Aparelho *',
                            hintText: 'Ex: Lavadora, Microondas, Ventilador',
                            searchFn: _searchTypes,
                            createFn: _createType,
                            getName: (item) => item.type,
                            getId: (item) => item.idType,
                            onAccept: (type) {
                              setState(() {
                                _selectedType = type;
                                _selectedBrand = null;
                                _selectedModel = null;
                              });
                              _brandController.clear();
                              _modelController.clear();
                            },
                            onClear: () {
                              setState(() {
                                _selectedType = null;
                                _selectedBrand = null;
                                _selectedModel = null;
                              });
                              _brandController.clear();
                              _modelController.clear();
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
                            hintText: 'Ex: LG, Samsung, Panasonic',
                            enabled: _selectedType != null,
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
                            parentKey: _selectedType?.idType,
                          );
                      final modelField =
                          TypeBrandModelAutocompleteFormField<Model>(
                            key: _modelFieldKey,
                            semanticsIdentifier: 'newOrder.newDeviceModel',
                            selectedItem: _selectedModel,
                            controller: _modelController,
                            headerLabelText: 'Modelo *',
                            hintText: 'Ex: HP1640 / GBH 2-24 D',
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
                            parentKey: (
                              _selectedType?.idType,
                              _selectedBrand?.idBrand,
                            ),
                          );

                      if (isCompact) {
                        return Column(
                          spacing: 12,
                          children: [typeField, brandField, modelField],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Expanded(child: typeField),
                          Expanded(child: brandField),
                          Expanded(child: modelField),
                        ],
                      );
                    },
                  ),
                  MultiSelectColorField(
                    semanticsIdentifier: 'newOrder.newDeviceColors',
                    headerLabelText: 'Cores do Aparelho *',
                    hintText: 'Pesquisar ou adicionar cor...',
                    suggestions: _colorSuggestions,
                    selectedColors: _selectedColors,
                    getSemanticsKey: (color) => CatalogNameKey.of(color.color),
                    onCreateColor: (name) async {
                      final created = _resolveColorModel(name.trim());
                      return created;
                    },
                    onColorAdded: (color) {
                      if (_selectedColors.any(
                        (c) =>
                            c.color.toLowerCase() == color.color.toLowerCase(),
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
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 560;
                      final highlightBorder = isCloned
                          ? Colors.amber.shade700
                          : null;
                      final labelField = CustomTextField(
                        semanticsIdentifier: 'newOrder.newDeviceLabel',
                        controller: _labelController,
                        headerLabel: labelRequired
                            ? 'Identificação / Etiqueta (diferencie este aparelho) *'
                            : 'Identificação / Etiqueta (opcional)',
                        hintText: identicalDevice != null && !isCloned
                            ? 'Já existe ${identicalDevice.apCode} igual. Ex: Fita azul no cabo'
                            : 'Ex: Fita azul no cabo / Equipe 03',
                        icon: Icons.label_outline,
                        selectedBorderColor: highlightBorder,
                        validator: (v) =>
                            labelRequired && (v == null || v.trim().isEmpty)
                            ? 'Informe uma identificação para diferenciar os aparelhos iguais'
                            : null,
                      );
                      final serialField = CustomTextField(
                        semanticsIdentifier: 'newOrder.newDeviceSerial',
                        controller: _serialController,
                        headerLabel: isCloned
                            ? 'Número de Série (recomendado para diferenciar)'
                            : 'Número de Série (opcional)',
                        hintText: 'Ex: MK-2026-99104',
                        icon: Icons.qr_code_2,
                        selectedBorderColor: highlightBorder,
                      );

                      final addLabelButton = Semantics(
                        identifier: 'newOrder.addDeviceLabel',
                        child: TextButton.icon(
                          onPressed: () =>
                              setState(() => _labelExpanded = true),
                          icon: const Icon(Icons.label_outline, size: 18),
                          label: const Text('Adicionar identificação'),
                        ),
                      );

                      if (!showLabel) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [serialField, addLabelButton],
                        );
                      }
                      if (isCompact) {
                        return Column(
                          spacing: 12,
                          children: [labelField, serialField],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Expanded(child: labelField),
                          Expanded(child: serialField),
                        ],
                      );
                    },
                  ),
                  CustomTextField(
                    semanticsIdentifier: 'newOrder.newDeviceNotes',
                    controller: _physicalNotesController,
                    headerLabel: 'Observações físicas / estado da carcaça',
                    hintText:
                        'Ex: Riscos na lateral esquerda, cabo sem plugue original',
                    maxLines: 2,
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: WsSpacing.md,
                      runSpacing: WsSpacing.sm,
                      children: [
                        Semantics(
                          identifier: 'newOrder.cancelNewDevice',
                          child: OutlinedButton(
                            onPressed: widget.onCancelNewDevice,
                            child: const Text('Voltar à lista'),
                          ),
                        ),
                        Semantics(
                          identifier: 'newOrder.confirmNewDevice',
                          child: FilledButton.icon(
                            onPressed: _submitNewDevice,
                            icon: const Icon(Icons.arrow_forward, size: 18),
                            label: const Text('Usar novo aparelho e avançar'),
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final blocked = device.isBlockedForNewOrder;
    final openOrderId = device.openOrderId ?? device.lastOrder?.orderId;

    final Color bgColor;
    final Color borderColor;
    final double borderWidth;
    if (blocked) {
      bgColor = device.disposed
          ? WsColors.surfaceSubtle
          : const Color(0xFFFFFBEB);
      borderColor = isHighlighted
          ? Colors.amber.shade600
          : device.disposed
          ? WsColors.border
          : const Color(0xFFFCD34D);
      borderWidth = isHighlighted ? 1.5 : 1;
    } else if (isSelected || isHighlighted) {
      bgColor = WsColors.primaryTint.withAlpha(80);
      borderColor = WsColors.primary;
      borderWidth = 1.5;
    } else {
      bgColor = Colors.white;
      borderColor = WsColors.border;
      borderWidth = 1;
    }

    return Semantics(
      identifier: 'newOrder.deviceCard.${device.apCode}',
      child: HoverableCard(
        onTap: blocked ? null : onSelect,
        padding: const EdgeInsets.all(16),
        color: bgColor,
        borderSide: BorderSide(color: borderColor, width: borderWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                WsDeviceCodeBadge(code: device.apCode),
                Text(
                  device.typeBrandModel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (device.hasOpenOrder)
                  _StatusPillBadge(
                    icon: Icons.build_circle_outlined,
                    label: openOrderId != null
                        ? 'Na oficina · OS #$openOrderId'
                        : 'Na oficina',
                    background: const Color(0xFFFEF3C7),
                    border: const Color(0xFFFCD34D),
                    foreground: Colors.orange.shade900,
                  )
                else if (device.disposed)
                  _StatusPillBadge(
                    icon: Icons.delete_outline,
                    label: 'Descartado',
                    background: Colors.red.shade50,
                    border: Colors.red.shade200,
                    foreground: Colors.red.shade800,
                  )
                else if (device.isOriginWithinWarranty)
                  const WsWarrantyBadge(),
                if (isHighlighted && !blocked)
                  const _StatusPillBadge(
                    icon: Icons.search,
                    label: 'Encontrado pela busca',
                    background: WsColors.primaryTint,
                    border: WsColors.primaryBorder,
                    foreground: WsColors.primaryDark,
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ...device.colors.map(
                  (c) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: WsColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: WsColors.border),
                    ),
                    child: Text(c, style: const TextStyle(fontSize: 12)),
                  ),
                ),
                if (device.serialNumber != null)
                  Text(
                    'S/N: ${device.serialNumber}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: WsColors.textSecondary,
                    ),
                  ),
              ],
            ),
            Row(
              spacing: 6,
              children: [
                Icon(
                  Icons.label_outline,
                  size: 16,
                  color: Colors.amber.shade800,
                ),
                Expanded(
                  child: Text(
                    'Identificação: ${device.label}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              'Estado físico: ${device.physicalNotes}',
              style: const TextStyle(
                fontSize: 13,
                color: WsColors.textSecondary,
              ),
            ),
            if (device.lastOrder case final last?) ...[
              Text(
                'Última OS',
                style: WsTextStyles.caption.copyWith(
                  color: WsColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              OrderStatusCompactCard(
                semanticsId: 'newOrder.device.${device.apCode}.lastOrder',
                orderNumber: last.orderId,
                status: last.status,
                problem: last.serviceSummary,
                entryDate: last.entryDate,
                departureDate: last.departureDate,
                value: last.totalValue,
              ),
            ],
            if (blocked)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: device.disposed
                      ? Colors.red.shade50
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                  border: Border.all(
                    color: device.disposed
                        ? Colors.red.shade200
                        : const Color(0xFFFCD34D),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Icon(
                      Icons.block,
                      size: 16,
                      color: device.disposed
                          ? Colors.red.shade800
                          : Colors.orange.shade900,
                    ),
                    Expanded(
                      child: Text(
                        device.hasOpenOrder
                            ? 'Este aparelho já possui uma OS em aberto. Abra a OS existente ou use "Clonar Aparelho" se for outro equipamento igual.'
                            : 'Aparelho descartado não pode receber nova OS. Use "Clonar Aparelho" se for outro equipamento igual.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: device.disposed
                              ? Colors.red.shade900
                              : Colors.orange.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 8),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (blocked) ...[
                    if (device.hasOpenOrder && openOrderId != null)
                      Semantics(
                        identifier:
                            'newOrder.openExistingOrder.${device.apCode}',
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              onOpenExistingOrder?.call(openOrderId),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text('Ver OS #$openOrderId'),
                        ),
                      ),
                    Semantics(
                      identifier: 'newOrder.cloneDevice.${device.apCode}',
                      child: FilledButton.icon(
                        onPressed: onClone,
                        icon: const Icon(
                          Icons.control_point_duplicate,
                          size: 16,
                        ),
                        label: const Text('Clonar Aparelho'),
                      ),
                    ),
                  ] else ...[
                    Semantics(
                      identifier: 'newOrder.cloneDevice.${device.apCode}',
                      child: OutlinedButton.icon(
                        onPressed: onClone,
                        icon: const Icon(
                          Icons.control_point_duplicate,
                          size: 16,
                        ),
                        label: const Text('Clonar Aparelho'),
                      ),
                    ),
                    Semantics(
                      identifier: 'newOrder.selectDevice.${device.apCode}',
                      child: FilledButton.icon(
                        onPressed: onSelect,
                        icon: const Icon(Icons.check, size: 16),
                        label: Text(
                          isSelected
                              ? 'Continuar com aparelho'
                              : 'Selecionar aparelho',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPillBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color border;
  final Color foreground;

  const _StatusPillBadge({
    required this.icon,
    required this.label,
    required this.background,
    required this.border,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(color: border),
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
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.shade400),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Icon(Icons.info_outline, color: Colors.amber.shade900),
          Expanded(
            child: Text(
              'Cadastro de NOVO aparelho físico baseado em $sourceApCode: '
              'esta ação cria um novo aparelho no sistema (com novo código AP-XXXX), '
              'além da nova OS. Preencha etiqueta e número de série para diferenciá-lo.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.amber.shade900,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        spacing: 12,
        children: [
          const Text(
            'Este cliente ainda não possui aparelhos físicos cadastrados.',
            style: TextStyle(color: WsColors.textSecondary),
          ),
          Semantics(
            identifier: 'newOrder.emptyAddDevice',
            child: ElevatedButton.icon(
              onPressed: onAddNew,
              icon: const Icon(Icons.add),
              label: const Text('Cadastrar primeiro aparelho'),
            ),
          ),
        ],
      ),
    );
  }
}
