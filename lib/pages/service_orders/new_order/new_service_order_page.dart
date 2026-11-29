import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_controller.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';
import 'package:provider/provider.dart';

class NewServiceOrderPage extends StatefulWidget {
  static const String route = 'new_service_order';

  const NewServiceOrderPage({super.key});

  @override
  State<NewServiceOrderPage> createState() => _NewServiceOrderPageState();
}

class _NewServiceOrderPageState extends State<NewServiceOrderPage> {
  late final NewServiceOrderController _controller;
  final _problemController = TextEditingController();
  final _observationController = TextEditingController();
  final _budgetFeeController = TextEditingController();
  final _warrantyDaysController = TextEditingController(text: '90');
  final _accessoryController = TextEditingController();

  final _typeController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _colorController = TextEditingController(text: 'Preto');
  final _labelController = TextEditingController();
  final _serialController = TextEditingController();

  bool _urgency = false;
  bool _revision = false;
  String? _warrantySuggestion;

  void _resetDeviceDraft() {
    _warrantySuggestion = null;
    _revision = false;
    _budgetFeeController.clear();
  }

  /// Decisão 7/13: aparelho na garantia sugere revisão, liga a origem e
  /// pré-preenche o problema da última OS.
  void _selectDevice(CustomerDeviceSummary device) {
    setState(() {
      _resetDeviceDraft();
      final last = device.lastOrder;
      if (device.inWarranty == true && last != null) {
        _revision = true;
        _budgetFeeController.text = '0,00';
        _warrantySuggestion =
            'Aparelho na garantia até ${device.warrantyUntil!.formatDate()} '
            '(OS #${last.id}). Sugerido abrir como revisão.';
        if (_problemController.text.trim().isEmpty) {
          _problemController.text = last.problem;
        }
      }
    });
    _controller.selectExistingDevice(device);
  }

  void _startNewDevice() {
    setState(_resetDeviceDraft);
    _controller.startNewDevice();
  }

  /// Decisão 5: "Clonar Aparelho" cria outro aparelho físico com os mesmos
  /// tipo, marca, modelo e cores.
  void _cloneDevice(CustomerDeviceSummary device) {
    setState(() {
      _resetDeviceDraft();
      _typeController.text = device.typeName;
      _brandController.text = device.brandName;
      _modelController.text = device.modelName;
      _colorController.text = device.colors.map((c) => c.name).join(', ');
      _labelController.clear();
      _serialController.clear();
    });
    _controller.startNewDevice(cloneFrom: device);
  }

  void _addTypedAccessory() {
    final name = _accessoryController.text.trim();
    if (name.isEmpty) return;
    if (!_controller.selectedAccessories.contains(name)) {
      _controller.toggleAccessory(name);
    }
    _accessoryController.clear();
  }

  @override
  void initState() {
    super.initState();
    _controller = NewServiceOrderController(
      serviceOrderRepository: context.read<ServiceOrderRepository>(),
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _problemController.dispose();
    _observationController.dispose();
    _budgetFeeController.dispose();
    _warrantyDaysController.dispose();
    _accessoryController.dispose();
    _typeController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _colorController.dispose();
    _labelController.dispose();
    _serialController.dispose();
    super.dispose();
  }

  Future<void> _handleToggleRevision(bool value) async {
    final device = _controller.selectedDevice;
    if (value && device != null && device.inWarranty == false) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => WsDialog(
          title: 'Garantia vencida',
          semanticsPrefix: 'newOrder.expiredWarrantyDialog',
          body: Text(
            device.warrantyUntil != null
                ? 'A garantia deste aparelho venceu em ${device.warrantyUntil!.formatDate()}. Deseja abrir mesmo assim como revisão (sem cobrança)?'
                : 'Este aparelho não possui garantia vigente. Deseja abrir mesmo assim como revisão (sem cobrança)?',
          ),
          secondaryAction: WsDialogAction(
            label: 'Cancelar',
            semanticsIdentifier: 'newOrder.expiredWarrantyDialog.cancel',
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          primaryAction: WsDialogAction(
            label: 'Confirmar revisão',
            semanticsIdentifier: 'newOrder.expiredWarrantyDialog.confirm',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ),
      );
      if (confirmed != true) return;
    }
    setState(() {
      _revision = value;
      _budgetFeeController.text = _revision ? '0,00' : '';
    });
  }

  Future<void> _submit() async {
    if (_problemController.text.trim().isEmpty) return;
    final budgetFee = _revision
        ? null
        : Money.tryParseBr(_budgetFeeController.text);
    final warrantyDays = int.tryParse(_warrantyDaysController.text.trim());

    final device = _controller.selectedDevice;
    final customer = _controller.selectedCustomer;
    if (customer == null) return;

    final created = device != null && !_controller.creatingNewDevice
        ? await _controller.submitForExistingDevice(
            customerDeviceId: device.id,
            problem: _problemController.text,
            observation: _observationController.text,
            budgetFee: budgetFee,
            urgency: _urgency,
            revision: _revision,
            originOrderId: _revision ? device.lastOrder?.id : null,
            warrantyDays: warrantyDays,
          )
        : await _controller.submitForNewDevice(
            customerId: customer.customerId,
            typeBrandModel: TypeBrandModelInput(
              type: _typeController.text.trim(),
              brand: _brandController.text.trim(),
              model: _modelController.text.trim(),
            ),
            colors: _colorController.text
                .split(',')
                .map((c) => c.trim())
                .where((c) => c.isNotEmpty)
                .toList(),
            label: _labelController.text.trim(),
            serialNumber: _serialController.text.trim(),
            problem: _problemController.text,
            observation: _observationController.text,
            budgetFee: budgetFee,
            urgency: _urgency,
            warrantyDays: warrantyDays,
          );

    if (created != null && mounted) {
      await WsNavigator.pushServiceOrderDetails(context, created.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<NewServiceOrderController>(
        child: WsScaffold(
          child: Consumer<NewServiceOrderController>(
            builder: (context, controller, _) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: WsSpacing.pageMaxWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: WsSpacing.lg,
                      children: [
                        const WsPageHeader(
                          title: 'Nova Ordem de Serviço',
                          subtitle:
                              'Identifique o cliente, selecione ou cadastre o aparelho e registre a entrada',
                        ),
                        Row(
                          spacing: WsSpacing.sm,
                          children: [
                            for (final (idx, label) in const [
                              (0, '1. Cliente'),
                              (1, '2. Aparelho'),
                              (2, '3. Ordem de Serviço'),
                            ])
                              Expanded(
                                child: Chip(
                                  backgroundColor: controller.currentStep == idx
                                      ? Theme.of(
                                          context,
                                        ).colorScheme.primaryContainer
                                      : null,
                                  label: Center(child: Text(label)),
                                ),
                              ),
                          ],
                        ),
                        if (controller.currentStep == 0)
                          WsCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: WsSpacing.md,
                              children: [
                                const Text(
                                  '1. Identificar cliente ou código AP-/OS-',
                                  style: WsTextStyles.h4,
                                ),
                                WsSearchBarWidget(
                                  semanticsIdentifier: 'newOrder.lookupField',
                                  labelText:
                                      'Digite nome, telefone, CPF, AP-1423 ou OS-1423...',
                                  onChanged: (v) =>
                                      unawaited(controller.lookup(v)),
                                  onClear: () =>
                                      unawaited(controller.lookup('')),
                                ),
                                if (controller.lookupCommand.running)
                                  const LinearProgressIndicator(),
                                for (final item in controller.lookupResults)
                                  Semantics(
                                    identifier:
                                        'newOrder.customer.${item.customerId}',
                                    button: true,
                                    child: ListTile(
                                      title: Text(item.name),
                                      subtitle: Text(
                                        [
                                          if (item.primaryPhone != null)
                                            item.primaryPhone!,
                                          if (item.cpf != null) item.cpf!,
                                        ].join(' · '),
                                      ),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: () =>
                                          controller.selectCustomer(item),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (controller.currentStep == 1)
                          WsCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: WsSpacing.md,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '2. Aparelho de ${controller.selectedCustomer?.name ?? ''}',
                                      style: WsTextStyles.h4,
                                    ),
                                    TextButton(
                                      onPressed: () => controller.setStep(0),
                                      child: const Text('Trocar cliente'),
                                    ),
                                  ],
                                ),
                                if (controller.loadDevicesCommand.running)
                                  const LinearProgressIndicator(),
                                for (final device in controller.customerDevices)
                                  Semantics(
                                    identifier: 'newOrder.device.${device.id}',
                                    button: true,
                                    selected:
                                        controller.selectedDevice?.id ==
                                        device.id,
                                    child: ListTile(
                                      selected:
                                          controller.selectedDevice?.id ==
                                          device.id,
                                      leading: WsDeviceCodeBadge(
                                        code: device.code,
                                      ),
                                      title: Text(device.displayName),
                                      subtitle: Wrap(
                                        spacing: 8,
                                        children: [
                                          if (device.warrantyUntil != null)
                                            WsWarrantyBadge(
                                              label: device.inWarranty == true
                                                  ? 'Garantia até ${device.warrantyUntil!.formatDate()}'
                                                  : 'Garantia vencida',
                                              expired:
                                                  device.inWarranty != true,
                                            ),
                                          if (controller.selectedDevice?.id ==
                                              device.id)
                                            Semantics(
                                              identifier:
                                                  'newOrder.device.${device.id}.matched',
                                              child: const Text(
                                                'Encontrado pela busca',
                                              ),
                                            ),
                                          if (device.hasOpenOrder)
                                            Semantics(
                                              identifier:
                                                  'newOrder.device.${device.id}.busy',
                                              label:
                                                  'Já está na oficina (OS #${device.openOrderId ?? device.lastOrder?.id ?? ''})',
                                              child: ExcludeSemantics(
                                                child: Text(
                                                  'Já está na oficina (OS #${device.openOrderId ?? device.lastOrder?.id ?? ''})',
                                                ),
                                              ),
                                            ),
                                          if (device.disposed)
                                            Semantics(
                                              identifier:
                                                  'newOrder.device.${device.id}.disposed',
                                              child: const Text('Descartado'),
                                            ),
                                        ],
                                      ),
                                      enabled:
                                          !device.disposed &&
                                          !device.hasOpenOrder,
                                      trailing: device.hasOpenOrder
                                          ? Wrap(
                                              spacing: 8,
                                              children: [
                                                Semantics(
                                                  identifier:
                                                      'newOrder.device.${device.id}.openOrder',
                                                  button: true,
                                                  child: TextButton(
                                                    onPressed: () => unawaited(
                                                      WsNavigator.pushServiceOrderDetails(
                                                        context,
                                                        device.openOrderId ??
                                                            device
                                                                .lastOrder!
                                                                .id,
                                                      ),
                                                    ),
                                                    child: const Text('Ver OS'),
                                                  ),
                                                ),
                                                Semantics(
                                                  identifier:
                                                      'newOrder.device.${device.id}.clone',
                                                  button: true,
                                                  child: FilledButton.tonalIcon(
                                                    onPressed: () =>
                                                        _cloneDevice(device),
                                                    icon: const Icon(
                                                      Icons.copy_outlined,
                                                    ),
                                                    label: const Text(
                                                      'Clonar Aparelho',
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            )
                                          : null,
                                      onTap: () => _selectDevice(device),
                                    ),
                                  ),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Semantics(
                                    identifier: 'newOrder.newDevice',
                                    button: true,
                                    child: OutlinedButton.icon(
                                      onPressed: _startNewDevice,
                                      icon: const Icon(Icons.add),
                                      label: const Text('Novo aparelho'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (controller.currentStep == 2)
                          WsCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: WsSpacing.md,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      '3. Dados da Ordem de Serviço',
                                      style: WsTextStyles.h4,
                                    ),
                                    TextButton(
                                      onPressed: () => controller.setStep(1),
                                      child: const Text('Voltar ao aparelho'),
                                    ),
                                  ],
                                ),
                                if (controller.cloneSource case final source?)
                                  Semantics(
                                    identifier: 'newOrder.cloneWarning',
                                    child: Text(
                                      'Você está cadastrando um NOVO aparelho físico, igual ao ${source.code}. O ${source.code} continua com a OS em aberto.',
                                    ),
                                  ),
                                if (_warrantySuggestion != null)
                                  Semantics(
                                    identifier: 'newOrder.warrantySuggestion',
                                    child: Text(_warrantySuggestion!),
                                  ),
                                if (controller.creatingNewDevice) ...[
                                  Semantics(
                                    identifier: 'newOrder.typeField',
                                    child: TextField(
                                      controller: _typeController,
                                      decoration: const InputDecoration(
                                        labelText: 'Tipo do aparelho',
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    identifier: 'newOrder.brandField',
                                    child: TextField(
                                      controller: _brandController,
                                      decoration: const InputDecoration(
                                        labelText: 'Marca',
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    identifier: 'newOrder.modelField',
                                    child: TextField(
                                      controller: _modelController,
                                      decoration: const InputDecoration(
                                        labelText: 'Modelo',
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    identifier: 'newOrder.colorField',
                                    child: TextField(
                                      controller: _colorController,
                                      decoration: const InputDecoration(
                                        labelText: 'Cor',
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    identifier: 'newOrder.labelField',
                                    child: TextField(
                                      controller: _labelController,
                                      decoration: const InputDecoration(
                                        labelText:
                                            'Identificação / Etiqueta (opcional)',
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    identifier: 'newOrder.serialField',
                                    child: TextField(
                                      controller: _serialController,
                                      decoration: const InputDecoration(
                                        labelText: 'Número de série (opcional)',
                                      ),
                                    ),
                                  ),
                                ],
                                Semantics(
                                  identifier: 'newOrder.problemField',
                                  child: TextField(
                                    controller: _problemController,
                                    maxLines: 3,
                                    decoration: const InputDecoration(
                                      labelText: 'Problema relatado *',
                                    ),
                                  ),
                                ),
                                Semantics(
                                  identifier: 'newOrder.observationField',
                                  child: TextField(
                                    controller: _observationController,
                                    maxLines: 2,
                                    decoration: const InputDecoration(
                                      labelText: 'Observações',
                                    ),
                                  ),
                                ),
                                Row(
                                  spacing: 12,
                                  children: [
                                    Expanded(
                                      child: Semantics(
                                        identifier: 'newOrder.budgetFeeField',
                                        child: TextField(
                                          controller: _budgetFeeController,
                                          enabled: !_revision,
                                          decoration: InputDecoration(
                                            labelText:
                                                'Taxa de orçamento (opcional)',
                                            helperText: _revision
                                                ? 'Revisão é sem cobrança. Desmarque a revisão para cobrar'
                                                : null,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Semantics(
                                        identifier:
                                            'newOrder.warrantyDaysField',
                                        child: TextField(
                                          controller: _warrantyDaysController,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: 'Garantia (dias)',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Semantics(
                                  identifier: 'newOrder.accessoryField',
                                  child: TextField(
                                    controller: _accessoryController,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Acessórios (digite e tecle Enter)',
                                    ),
                                    onChanged: (v) => unawaited(
                                      controller.loadAccessories(
                                        query: v.trim().isEmpty ? null : v,
                                        typeId:
                                            controller.selectedDevice?.typeId,
                                      ),
                                    ),
                                    onSubmitted: (_) => _addTypedAccessory(),
                                  ),
                                ),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    for (final name in {
                                      ...controller.accessorySuggestions.map(
                                        (s) => s.name,
                                      ),
                                      ...controller.accessoryResults.map(
                                        (s) => s.name,
                                      ),
                                      ...controller.selectedAccessories,
                                    })
                                      Semantics(
                                        identifier: 'newOrder.accessory.$name',
                                        child: FilterChip(
                                          label: Text(name),
                                          selected: controller
                                              .selectedAccessories
                                              .contains(name),
                                          onSelected: (_) =>
                                              controller.toggleAccessory(name),
                                        ),
                                      ),
                                  ],
                                ),
                                Row(
                                  spacing: 16,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Semantics(
                                          identifier: 'newOrder.urgencySwitch',
                                          child: Switch(
                                            value: _urgency,
                                            onChanged: (v) =>
                                                setState(() => _urgency = v),
                                          ),
                                        ),
                                        const Text('Urgente'),
                                      ],
                                    ),
                                    if (!controller.creatingNewDevice)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Semantics(
                                            identifier:
                                                'newOrder.revisionSwitch',
                                            child: Switch(
                                              value: _revision,
                                              onChanged: _handleToggleRevision,
                                            ),
                                          ),
                                          const Text('Revisão / Garantia'),
                                        ],
                                      ),
                                  ],
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Semantics(
                                    identifier: 'newOrder.submitButton',
                                    button: true,
                                    child: FilledButton(
                                      onPressed:
                                          controller.submitCommand.running
                                          ? null
                                          : _submit,
                                      child: controller.submitCommand.running
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Text('Abrir OS'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
