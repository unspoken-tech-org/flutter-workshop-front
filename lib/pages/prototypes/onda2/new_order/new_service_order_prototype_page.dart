import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/models/new_order_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/customer_step_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/order_step_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/step_indicator_bar.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/widgets/onda2_prototype_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:go_router/go_router.dart';

class NewServiceOrderPrototypePage extends StatefulWidget {
  static const route = 'proto-new-order';

  const NewServiceOrderPrototypePage({super.key});

  @override
  State<NewServiceOrderPrototypePage> createState() =>
      _NewServiceOrderPrototypePageState();
}

class _NewServiceOrderPrototypePageState
    extends State<NewServiceOrderPrototypePage> {
  final List<MockCustomer> _customers = List<MockCustomer>.from(
    NewOrderMockData.customers,
  );

  int _currentStep = 1;

  MockCustomer? _selectedCustomer;
  bool _isQuickCustomerRegister = false;

  MockPhysicalDevice? _selectedExistingDevice;
  String? _highlightedApCode;
  NewDeviceDraft? _newDeviceDraft;
  bool _showNewDeviceForm = false;

  void _handleSelectCustomer(
    MockCustomer customer, {
    MockPhysicalDevice? matchedDevice,
  }) {
    final canPreselect =
        matchedDevice != null && !matchedDevice.isBlockedForNewOrder;
    setState(() {
      _selectedCustomer = customer;
      _isQuickCustomerRegister = false;
      _selectedExistingDevice = canPreselect ? matchedDevice : null;
      _highlightedApCode = matchedDevice?.apCode;
      _newDeviceDraft = null;
      _showNewDeviceForm = false;
      _currentStep = 2;
    });

    if (matchedDevice != null && matchedDevice.isBlockedForNewOrder) {
      SnackBarUtil().hideCurrent();
      SnackBarUtil().showWarning(
        matchedDevice.hasOpenOrder
            ? '${matchedDevice.apCode} já possui a OS #${matchedDevice.openOrderId ?? ''} em aberto. Abra a OS existente ou use "Clonar Aparelho".'
            : '${matchedDevice.apCode} foi descartado e não pode receber nova OS. Use "Clonar Aparelho" se for outro equipamento igual.',
      );
    }
  }

  void _handleCreateQuickCustomer(MockCustomer customer) {
    setState(() {
      _customers.insert(0, customer);
      _selectedCustomer = customer;
      _isQuickCustomerRegister = false;
      _selectedExistingDevice = null;
      _highlightedApCode = null;
      _newDeviceDraft = null;
      _showNewDeviceForm = true;
      _currentStep = 2;
    });
  }

  void _handleSelectExistingDevice(MockPhysicalDevice device) {
    if (device.isBlockedForNewOrder) return;
    setState(() {
      _selectedExistingDevice = device;
      _newDeviceDraft = null;
      _showNewDeviceForm = false;
      _currentStep = 3;
    });
  }

  void _handleOpenExistingOrder(int orderId) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.pushNamed(ServiceOrderDetailsPrototypePage.route));
      return;
    }
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showInfo('Abrindo detalhes da OS #$orderId.');
  }

  void _handleCloneDevice(MockPhysicalDevice source) {
    setState(() {
      _selectedExistingDevice = null;
      _newDeviceDraft = NewDeviceDraft(
        type: source.type,
        brand: source.brand,
        model: source.model,
        colors: List<String>.from(source.colors),
        clonedFromExisting: true,
        sourceApCode: source.apCode,
      );
      _showNewDeviceForm = true;
    });

    SnackBarUtil().hideCurrent();
    SnackBarUtil().showWarning(
      'Atenção: "Clonar Aparelho" cadastra um NOVO aparelho físico '
      '(além da OS), e não apenas uma nova OS em ${source.apCode}.',
    );
  }

  void _handleOpenBlankNewDevice() {
    setState(() {
      _selectedExistingDevice = null;
      _newDeviceDraft = NewDeviceDraft();
      _showNewDeviceForm = true;
    });
  }

  void _handleConfirmNewDevice(NewDeviceDraft draft) {
    setState(() {
      _selectedExistingDevice = null;
      _newDeviceDraft = draft;
      _showNewDeviceForm = false;
      _currentStep = 3;
    });
  }

  void _resetAll() {
    setState(() {
      _currentStep = 1;
      _selectedCustomer = null;
      _isQuickCustomerRegister = false;
      _selectedExistingDevice = null;
      _highlightedApCode = null;
      _newDeviceDraft = null;
      _showNewDeviceForm = false;
    });
  }

  Future<void> _handleSubmitOrder(OrderSubmissionPayload payload) async {
    final customer = _selectedCustomer;
    if (customer == null) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _OrderCreatedSummaryDialog(
        customer: customer,
        existingDevice: _selectedExistingDevice,
        newDeviceDraft: _newDeviceDraft,
        payload: payload,
        onNewOrder: () {
          Navigator.of(dialogContext).pop();
          _resetAll();
        },
        onKeepEditing: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = _selectedCustomer;
    final canAccessStep2 = customer != null;
    final canAccessStep3 =
        customer != null &&
        (_selectedExistingDevice != null || _newDeviceDraft != null);

    return Onda2PrototypeScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  const WsPageHeader(
                    title: 'Nova Ordem de Serviço',
                    subtitle:
                        'Busque o cliente, aparelho ou OS anterior, selecione o equipamento e registre a entrada.',
                  ),
                  StepIndicatorBar(
                    currentStep: _currentStep,
                    canAccessStep2: canAccessStep2,
                    canAccessStep3: canAccessStep3,
                    onStepTap: (step) => setState(() => _currentStep = step),
                  ),
                  if (_currentStep == 1)
                    CustomerStepSection(
                      customers: _customers,
                      selectedCustomer: customer,
                      isQuickRegister: _isQuickCustomerRegister,
                      onSelectCustomer: _handleSelectCustomer,
                      onToggleQuickRegister: (value) =>
                          setState(() => _isQuickCustomerRegister = value),
                      onCreateQuickCustomer: _handleCreateQuickCustomer,
                    )
                  else if (_currentStep == 2 && customer != null)
                    DeviceStepSection(
                      customer: customer,
                      customerDevices: NewOrderMockData.devicesForCustomer(
                        customer.id,
                      ),
                      selectedDevice: _selectedExistingDevice,
                      highlightedApCode: _highlightedApCode,
                      newDeviceDraft: _newDeviceDraft,
                      showNewDeviceForm: _showNewDeviceForm,
                      onSelectExistingDevice: _handleSelectExistingDevice,
                      onOpenExistingOrder: _handleOpenExistingOrder,
                      onCloneDevice: _handleCloneDevice,
                      onOpenBlankNewDevice: _handleOpenBlankNewDevice,
                      onCancelNewDevice: () =>
                          setState(() => _showNewDeviceForm = false),
                      onConfirmNewDevice: _handleConfirmNewDevice,
                      onBackToCustomer: () => setState(() => _currentStep = 1),
                    )
                  else if (_currentStep == 3 && customer != null)
                    OrderStepSection(
                      customer: customer,
                      selectedDevice: _selectedExistingDevice,
                      newDeviceDraft: _newDeviceDraft,
                      onChangeDeviceOrCustomer: () =>
                          setState(() => _currentStep = 2),
                      onSubmitOrder: _handleSubmitOrder,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCreatedSummaryDialog extends StatelessWidget {
  final MockCustomer customer;
  final MockPhysicalDevice? existingDevice;
  final NewDeviceDraft? newDeviceDraft;
  final OrderSubmissionPayload payload;
  final VoidCallback onNewOrder;
  final VoidCallback onKeepEditing;

  const _OrderCreatedSummaryDialog({
    required this.customer,
    required this.existingDevice,
    required this.newDeviceDraft,
    required this.payload,
    required this.onNewOrder,
    required this.onKeepEditing,
  });

  @override
  Widget build(BuildContext context) {
    final deviceLabel = existingDevice != null
        ? '${existingDevice!.apCode} — ${existingDevice!.typeBrandModel} (${existingDevice!.label})'
        : 'NOVO APARELHO — ${newDeviceDraft?.type ?? ''} ${newDeviceDraft?.brand ?? ''} ${newDeviceDraft?.model ?? ''} (${newDeviceDraft?.label ?? ''})';

    return WsDialog(
      title: 'OS aberta com sucesso!',
      subtitle: 'OS #1124',
      icon: Icons.check_circle_outline,
      semanticsPrefix: 'proto.newOrder.dialog',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text('Cliente: ${customer.name}'),
          Text('Aparelho: $deviceLabel'),
          Text('Defeito: ${payload.problem}'),
          Text(
            'Acessórios: ${payload.accessories.isEmpty ? 'Nenhum' : payload.accessories.join(', ')}',
          ),
          Text('Garantia: ${payload.warrantyDays} dias'),
          Text('Urgência: ${payload.hasUrgency ? 'Sim' : 'Não'}'),
          Text(
            'Revisão: ${payload.isRevision ? 'Sim (OS origem #${payload.originOrderId ?? '-'})' : 'Não'}',
          ),
          Text(
            'Taxa de orçamento: ${payload.inspectionFee?.toBrCurrency ?? 'R\$ 0,00'}',
          ),
          if (payload.notes.isNotEmpty) Text('Obs.: ${payload.notes}'),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Fechar',
        semanticsIdentifier: 'proto.newOrder.dialogKeepEditing',
        onPressed: onKeepEditing,
      ),
      primaryAction: WsDialogAction(
        label: 'Nova OS',
        semanticsIdentifier: 'proto.newOrder.dialogResetOrder',
        onPressed: onNewOrder,
      ),
      onClose: onKeepEditing,
    );
  }
}
