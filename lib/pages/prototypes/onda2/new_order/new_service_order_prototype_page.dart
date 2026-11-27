import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/models/new_order_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/ap_quick_lookup_bar.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/customer_step_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/order_step_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/widgets/step_indicator_bar.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';

class NewServiceOrderPrototypePage extends StatefulWidget {
  static const route = 'proto-new-order';

  const NewServiceOrderPrototypePage({super.key});

  @override
  State<NewServiceOrderPrototypePage> createState() =>
      _NewServiceOrderPrototypePageState();
}

class _NewServiceOrderPrototypePageState
    extends State<NewServiceOrderPrototypePage> {
  int _currentStep = 1;
  String? _apLookupError;

  MockCustomer? _selectedCustomer;
  bool _isQuickCustomerRegister = false;

  MockPhysicalDevice? _selectedExistingDevice;
  NewDeviceDraft? _newDeviceDraft;
  bool _showNewDeviceForm = false;

  void _handleApLookup(String rawCode) {
    final device = NewOrderMockData.findDeviceByApCode(rawCode);
    if (device == null) {
      setState(() {
        _apLookupError =
            'Código "$rawCode" não encontrado. Tente AP-0482, AP-0190 ou AP-0512.';
      });
      return;
    }

    final customer = NewOrderMockData.findCustomerById(device.customerId);
    if (customer == null) return;

    setState(() {
      _apLookupError = null;
      _selectedCustomer = customer;
      _isQuickCustomerRegister = false;
      _selectedExistingDevice = device;
      _newDeviceDraft = null;
      _showNewDeviceForm = false;
      _currentStep = 3;
    });

    SnackBarUtil().hideCurrent();
    SnackBarUtil().showInfo(
      '${device.apCode} carregado (${customer.name}). Pulando direto para os Dados da OS.',
    );
  }

  void _handleSelectCustomer(MockCustomer customer) {
    setState(() {
      _selectedCustomer = customer;
      _isQuickCustomerRegister = false;
      _selectedExistingDevice = null;
      _newDeviceDraft = null;
      _showNewDeviceForm = false;
      _currentStep = 2;
    });
  }

  void _handleCreateQuickCustomer(MockCustomer customer) {
    setState(() {
      _selectedCustomer = customer;
      _isQuickCustomerRegister = false;
      _selectedExistingDevice = null;
      _newDeviceDraft = null;
      _showNewDeviceForm = true;
      _currentStep = 2;
    });
  }

  void _handleSelectExistingDevice(MockPhysicalDevice device) {
    setState(() {
      _selectedExistingDevice = device;
      _newDeviceDraft = null;
      _showNewDeviceForm = false;
      _currentStep = 3;
    });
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
      'Atenção: "+ Outro aparelho igual" cadastra um NOVO aparelho físico '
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
      _apLookupError = null;
      _selectedCustomer = null;
      _isQuickCustomerRegister = false;
      _selectedExistingDevice = null;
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

    return WsScaffold(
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
                  const _PrototypePageHeader(),
                  ApQuickLookupBar(
                    errorText: _apLookupError,
                    onSearch: _handleApLookup,
                  ),
                  StepIndicatorBar(
                    currentStep: _currentStep,
                    canAccessStep2: canAccessStep2,
                    canAccessStep3: canAccessStep3,
                    onStepTap: (step) => setState(() => _currentStep = step),
                  ),
                  if (_currentStep == 1)
                    CustomerStepSection(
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
                      newDeviceDraft: _newDeviceDraft,
                      showNewDeviceForm: _showNewDeviceForm,
                      onSelectExistingDevice: _handleSelectExistingDevice,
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

class _PrototypePageHeader extends StatelessWidget {
  const _PrototypePageHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Row(
          spacing: 10,
          children: [
            Icon(Icons.point_of_sale_outlined, size: 30),
            Expanded(
              child: Text(
                'Nova Ordem de Serviço (Fluxo de Balcão)',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        Text(
          'Protótipo interativo Onda 2 • Dados fictícios para validação do fluxo em 3 passos e atalho AP-XXXX.',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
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

    return AlertDialog(
      title: const Row(
        spacing: 8,
        children: [
          Icon(Icons.check_circle, color: Colors.green),
          Expanded(child: Text('OS simulada com sucesso!')),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Text(
              'OS #1124 (simulada)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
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
              'Taxa de orçamento: ${payload.inspectionFee?.toBrCurrency ?? 'Não informada'}',
            ),
            if (payload.notes.isNotEmpty) Text('Obs.: ${payload.notes}'),
          ],
        ),
      ),
      actions: [
        Semantics(
          identifier: 'proto.newOrder.dialogKeepEditing',
          child: TextButton(
            onPressed: onKeepEditing,
            child: const Text('Fechar'),
          ),
        ),
        Semantics(
          identifier: 'proto.newOrder.dialogResetOrder',
          child: ElevatedButton(
            onPressed: onNewOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black87,
              foregroundColor: Colors.white,
            ),
            child: const Text('Nova OS (limpar)'),
          ),
        ),
      ],
    );
  }
}
