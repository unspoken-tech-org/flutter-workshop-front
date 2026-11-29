import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/widgets/customer_header_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/widgets/duplicate_physical_device_modal.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/widgets/duplicate_warning_banner.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/widgets/new_order_for_device_modal.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/widgets/physical_device_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/widgets/unify_devices_modal.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/widgets/onda2_prototype_scaffold.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

class CustomerDevicesPrototypePage extends StatefulWidget {
  static const String route = 'prototypes_onda2_customer_devices';

  const CustomerDevicesPrototypePage({super.key});

  @override
  State<CustomerDevicesPrototypePage> createState() =>
      _CustomerDevicesPrototypePageState();
}

class _CustomerDevicesPrototypePageState
    extends State<CustomerDevicesPrototypePage> {
  late ProtoCustomerProfile _customer;
  late List<ProtoPhysicalDevice> _devices;
  final Set<String> _dismissedDuplicateSignatures = {};
  final Set<String> _expandedDeviceCodes = {};
  int _nextDeviceNumber = 520;
  int _nextOrderNumber = 1510;

  @override
  void initState() {
    super.initState();
    _customer = CustomerDevicesMockData.customer;
    _devices = CustomerDevicesMockData.initialDevices();
  }

  void _resetPrototype() {
    setState(() {
      _customer = CustomerDevicesMockData.customer;
      _devices = CustomerDevicesMockData.initialDevices();
      _dismissedDuplicateSignatures.clear();
      _expandedDeviceCodes.clear();
      _nextDeviceNumber = 520;
      _nextOrderNumber = 1510;
    });
    _showFeedback('Estado do protótipo reiniciado.');
  }

  void _handleCustomerUpdated(ProtoCustomerProfile updated) {
    setState(() {
      _customer = updated;
    });
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showSuccess('Dados do cliente atualizados.');
  }

  void _dismissDuplicateGroup(String signature) {
    setState(() {
      _dismissedDuplicateSignatures.add(signature);
    });
    _showFeedback(
      'Aviso pulado por agora (vale apenas nesta sessão e volta ao recarregar a página).',
    );
  }

  static bool _isBlankLabel(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty || trimmed.toLowerCase() == 'sem etiqueta';
  }

  static bool _isBlank(String? value) => (value?.trim() ?? '').isEmpty;

  Future<void> _openUnifyModal(ProtoDuplicateGroup group) async {
    final targetCode = await UnifyDevicesModal.show(context, group: group);
    if (!mounted || targetCode == null) return;

    final absorbed = group.devices.where((d) => d.code != targetCode).toList();
    final target = group.devices.firstWhere((d) => d.code == targetCode);
    final mergedOrders = [
      ...target.orders,
      ...absorbed.expand((d) => d.orders),
    ];

    var mergedLabel = target.label;
    if (_isBlankLabel(mergedLabel)) {
      for (final d in absorbed) {
        if (!_isBlankLabel(d.label)) {
          mergedLabel = d.label;
          break;
        }
      }
    }

    var mergedSerial = target.serialNumber;
    if (_isBlank(mergedSerial)) {
      for (final d in absorbed) {
        if (!_isBlank(d.serialNumber)) {
          mergedSerial = d.serialNumber;
          break;
        }
      }
    }

    var mergedNotes = target.physicalNotes;
    if (_isBlank(mergedNotes)) {
      for (final d in absorbed) {
        if (!_isBlank(d.physicalNotes)) {
          mergedNotes = d.physicalNotes;
          break;
        }
      }
    }

    final absorbedCodes = absorbed.map((d) => d.code).toSet();
    final mergedDevice = target.copyWith(
      label: mergedLabel,
      serialNumber: mergedSerial,
      physicalNotes: mergedNotes,
      orders: mergedOrders,
    );

    setState(() {
      _devices = _devices
          .where((d) => !absorbedCodes.contains(d.code))
          .map((d) => d.code == targetCode ? mergedDevice : d)
          .toList();
      _expandedDeviceCodes.add(targetCode);
    });

    _showFeedback(
      'Unificação concluída: ${absorbedCodes.join(', ')} absorvido(s) em $targetCode '
      '(${mergedOrders.length} OS preservadas).',
    );
  }

  Future<void> _handleNewOrder(ProtoPhysicalDevice device) async {
    if (device.isDisposed || device.hasOpenOrder) return;
    final result = await NewOrderForDeviceModal.show(
      context,
      device: device,
      referenceDate: CustomerDevicesMockData.referenceToday,
    );
    if (!mounted || result == null) return;

    final newOrderNumber = _nextOrderNumber++;
    final newOrder = ProtoServiceOrder(
      orderNumber: newOrderNumber,
      problem: result.problem,
      status: StatusEnum.newDevice,
      entryDate: CustomerDevicesMockData.referenceToday,
      totalValue: result.budgetFee,
      hasUrgency: result.hasUrgency,
      isRevision: result.isRevision,
      warrantyDays: result.warrantyDays,
    );

    setState(() {
      _devices = _devices
          .map(
            (d) => d.code == device.code
                ? d.copyWith(orders: [newOrder, ...d.orders])
                : d,
          )
          .toList();
      _expandedDeviceCodes.add(device.code);
    });

    SnackBarUtil().hideCurrent();
    SnackBarUtil().showSuccess(
      'OS #$newOrderNumber criada no aparelho ${device.code} '
      '(${device.fullTitle}).',
    );
  }

  Future<void> _handleAddSimilarDevice(ProtoPhysicalDevice template) async {
    final result = await DuplicatePhysicalDeviceModal.show(
      context,
      template: template,
    );
    if (!mounted || result == null) return;

    final newCode = 'AP-${_nextDeviceNumber.toString().padLeft(4, '0')}';
    final newOrderNumber = _nextOrderNumber++;
    _nextDeviceNumber++;

    final newDevice = ProtoPhysicalDevice(
      code: newCode,
      type: template.type,
      brand: template.brand,
      model: template.model,
      colors: result.colors,
      label: result.label,
      serialNumber: result.serialNumber,
      physicalNotes: result.physicalNotes,
      orders: [
        ProtoServiceOrder(
          orderNumber: newOrderNumber,
          problem: 'Avaliação inicial do novo aparelho físico',
          status: StatusEnum.newDevice,
          entryDate: CustomerDevicesMockData.referenceToday,
          totalValue: Money.zero,
        ),
      ],
    );

    setState(() {
      _devices = [newDevice, ..._devices];
    });

    SnackBarUtil().hideCurrent();
    SnackBarUtil().showSuccess(
      'Novo aparelho físico $newCode ("${result.label}") cadastrado!',
    );
  }

  void _toggleExpand(String code) {
    setState(() {
      if (_expandedDeviceCodes.contains(code)) {
        _expandedDeviceCodes.remove(code);
      } else {
        _expandedDeviceCodes.add(code);
      }
    });
  }

  void _showFeedback(String message) {
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showInfo(message);
  }

  @override
  Widget build(BuildContext context) {
    final totalOrdersCount = _devices.fold<int>(
      0,
      (sum, d) => sum + d.orders.length,
    );
    final duplicateGroups =
        CustomerDevicesMockData.detectPossibleDuplicates(_devices)
            .where((g) => !_dismissedDuplicateSignatures.contains(g.signature))
            .toList();

    return Onda2PrototypeScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final header = CustomerHeaderCard(
                      customer: _customer,
                      physicalDeviceCount: _devices.length,
                      totalOrdersCount: totalOrdersCount,
                      onCustomerUpdated: _handleCustomerUpdated,
                      onResetMock: _resetPrototype,
                    );
                    final devices = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DevicesSectionHeader(
                          trailing: duplicateGroups.isEmpty
                              ? null
                              : DuplicateNoticeChip(
                                  groups: duplicateGroups,
                                  onUnify: (g) => unawaited(_openUnifyModal(g)),
                                  onDismiss: (g) =>
                                      _dismissDuplicateGroup(g.signature),
                                ),
                        ),
                        const SizedBox(height: 12),
                        if (_devices.isEmpty)
                          const EmptyListWidget(
                            message: 'Nenhum aparelho físico cadastrado.',
                          )
                        else
                          ..._devices.map(
                            (device) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: PhysicalDeviceCard(
                                device: device,
                                isExpanded: _expandedDeviceCodes.contains(
                                  device.code,
                                ),
                                referenceDate:
                                    CustomerDevicesMockData.referenceToday,
                                onToggleExpand: () =>
                                    _toggleExpand(device.code),
                                onNewOrder: () =>
                                    unawaited(_handleNewOrder(device)),
                                onAddSimilar: () =>
                                    unawaited(_handleAddSimilarDevice(device)),
                              ),
                            ),
                          ),
                      ],
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [header, devices],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DevicesSectionHeader extends StatelessWidget {
  final Widget? trailing;

  const _DevicesSectionHeader({this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: WsSpacing.sm),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Aparelhos do Cliente', style: WsTextStyles.sectionTitle),
          ?trailing,
        ],
      ),
    );
  }
}
