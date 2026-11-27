import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_mock_data.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/shared/status_cell.dart';

class DuplicateGroupCard extends StatefulWidget {
  final DuplicateMergeSessionItem item;
  final void Function(int targetDeviceCode, Set<int> absorbedDeviceCodes)
  onMergeConfirmed;
  final VoidCallback onSkip;
  final VoidCallback onUndo;

  const DuplicateGroupCard({
    super.key,
    required this.item,
    required this.onMergeConfirmed,
    required this.onSkip,
    required this.onUndo,
  });

  @override
  State<DuplicateGroupCard> createState() => _DuplicateGroupCardState();
}

class _DuplicateGroupCardState extends State<DuplicateGroupCard> {
  late int _targetDeviceCode;
  late Set<int> _absorbedDeviceCodes;

  @override
  void initState() {
    super.initState();
    _syncSelectionFromItem();
  }

  @override
  void didUpdateWidget(covariant DuplicateGroupCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.group.id != widget.item.group.id ||
        oldWidget.item.resolution != widget.item.resolution) {
      _syncSelectionFromItem();
    }
  }

  void _syncSelectionFromItem() {
    final group = widget.item.group;
    _targetDeviceCode = widget.item.targetDeviceCode ?? group.oldestDeviceCode;
    if (widget.item.absorbedDeviceCodes.isNotEmpty) {
      _absorbedDeviceCodes = {...widget.item.absorbedDeviceCodes};
    } else {
      _absorbedDeviceCodes = group.devices
          .map((d) => d.deviceCode)
          .where((code) => code != _targetDeviceCode)
          .toSet();
    }
  }

  void _selectTarget(int newTarget) {
    setState(() {
      final previousTarget = _targetDeviceCode;
      _targetDeviceCode = newTarget;
      _absorbedDeviceCodes.remove(newTarget);
      if (widget.item.group.devices.length == 2) {
        _absorbedDeviceCodes.add(previousTarget);
      }
    });
  }

  void _toggleAbsorb(int deviceCode, bool selected) {
    setState(() {
      if (selected) {
        _absorbedDeviceCodes.add(deviceCode);
      } else {
        _absorbedDeviceCodes.remove(deviceCode);
      }
    });
  }

  Future<void> _openConfirmDialog() async {
    final group = widget.item.group;
    final absorbedDevices = group.devices
        .where((d) => _absorbedDeviceCodes.contains(d.deviceCode))
        .toList();
    if (absorbedDevices.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => DuplicateMergeConfirmDialog(
        groupId: group.id,
        customerName: group.customerName,
        targetDeviceCode: _targetDeviceCode,
        absorbedDevices: absorbedDevices,
      ),
    );

    if (confirmed == true && mounted) {
      widget.onMergeConfirmed(_targetDeviceCode, {..._absorbedDeviceCodes});
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.item.group;
    final resolution = widget.item.resolution;
    final isPending = resolution == DuplicateGroupResolution.pending;
    final hasMultiAbsorbChoice = group.devices.length >= 3;
    final canMerge = isPending && _absorbedDeviceCodes.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: switch (resolution) {
            DuplicateGroupResolution.pending => Colors.grey.shade300,
            DuplicateGroupResolution.merged => WsColors.success.withValues(
              alpha: 0.5,
            ),
            DuplicateGroupResolution.skipped => Colors.orange.shade300,
          },
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GroupHeader(item: widget.item),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 780;
              if (isWide) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < group.devices.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: _DeviceCandidateCard(
                            groupId: group.id,
                            device: group.devices[i],
                            isTarget:
                                group.devices[i].deviceCode ==
                                _targetDeviceCode,
                            isAbsorbed: _absorbedDeviceCodes.contains(
                              group.devices[i].deviceCode,
                            ),
                            showAbsorbCheckbox: hasMultiAbsorbChoice,
                            isInteractive: isPending,
                            onSelectTarget: () =>
                                _selectTarget(group.devices[i].deviceCode),
                            onToggleAbsorb: (checked) => _toggleAbsorb(
                              group.devices[i].deviceCode,
                              checked,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  for (var i = 0; i < group.devices.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _DeviceCandidateCard(
                      groupId: group.id,
                      device: group.devices[i],
                      isTarget:
                          group.devices[i].deviceCode == _targetDeviceCode,
                      isAbsorbed: _absorbedDeviceCodes.contains(
                        group.devices[i].deviceCode,
                      ),
                      showAbsorbCheckbox: hasMultiAbsorbChoice,
                      isInteractive: isPending,
                      onSelectTarget: () =>
                          _selectTarget(group.devices[i].deviceCode),
                      onToggleAbsorb: (checked) =>
                          _toggleAbsorb(group.devices[i].deviceCode, checked),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          _GroupActionsFooter(
            groupId: group.id,
            resolution: resolution,
            targetDeviceCode: _targetDeviceCode,
            absorbedCount: _absorbedDeviceCodes.length,
            canMerge: canMerge,
            onMergePressed: _openConfirmDialog,
            onSkipPressed: widget.onSkip,
            onUndoPressed: widget.onUndo,
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final DuplicateMergeSessionItem item;

  const _GroupHeader({required this.item});

  @override
  Widget build(BuildContext context) {
    final group = item.group;

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_outline, size: 18),
                const SizedBox(width: 6),
                Text(
                  group.customerName,
                  style: WsTextStyles.h3.copyWith(color: WsColors.dark),
                ),
                const SizedBox(width: 8),
                Text(
                  group.customerPhone,
                  style: WsTextStyles.body2.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.devices_other_outlined,
                  size: 16,
                  color: Colors.grey.shade700,
                ),
                const SizedBox(width: 6),
                Text(
                  group.deviceSummary,
                  style: WsTextStyles.subtitle2.copyWith(
                    color: Colors.grey.shade800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (group.nonOverlappingVisits)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: WsColors.secondaryLight.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: WsColors.secondaryLight),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.event_available,
                      size: 15,
                      color: WsColors.secondaryDark,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Passagens sem sobreposição',
                      style: WsTextStyles.caption.copyWith(
                        color: WsColors.secondaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            if (item.resolution != DuplicateGroupResolution.pending)
              _ResolutionBadge(item: item),
          ],
        ),
      ],
    );
  }
}

class _ResolutionBadge extends StatelessWidget {
  final DuplicateMergeSessionItem item;

  const _ResolutionBadge({required this.item});

  @override
  Widget build(BuildContext context) {
    final isMerged = item.resolution == DuplicateGroupResolution.merged;
    final bgColor = isMerged ? Colors.green.shade50 : Colors.orange.shade50;
    final borderColor = isMerged
        ? Colors.green.shade300
        : Colors.orange.shade300;
    final textColor = isMerged ? Colors.green.shade800 : Colors.orange.shade900;
    final label = isMerged
        ? 'Unificado em AP-${item.targetDeviceCode}'
        : 'Mantidos separados (pulado)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: WsTextStyles.caption.copyWith(
          color: textColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _DeviceCandidateCard extends StatelessWidget {
  final String groupId;
  final DuplicateDeviceCandidateMock device;
  final bool isTarget;
  final bool isAbsorbed;
  final bool showAbsorbCheckbox;
  final bool isInteractive;
  final VoidCallback onSelectTarget;
  final ValueChanged<bool> onToggleAbsorb;

  const _DeviceCandidateCard({
    required this.groupId,
    required this.device,
    required this.isTarget,
    required this.isAbsorbed,
    required this.showAbsorbCheckbox,
    required this.isInteractive,
    required this.onSelectTarget,
    required this.onToggleAbsorb,
  });

  @override
  Widget build(BuildContext context) {
    final borderSide = isTarget
        ? const BorderSide(color: WsColors.primary, width: 2)
        : isAbsorbed
        ? BorderSide(color: Colors.amber.shade700, width: 1.5)
        : BorderSide(color: Colors.grey.shade300);

    final bgColor = isTarget
        ? WsColors.primaryLight.withValues(alpha: 0.14)
        : isAbsorbed
        ? Colors.amber.shade50.withValues(alpha: 0.45)
        : Colors.grey.shade50;

    return HoverableCard(
      onTap: isInteractive ? onSelectTarget : null,
      color: bgColor,
      borderSide: borderSide,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                identifier:
                    'proto.duplicates.group.$groupId.target.${device.deviceCode}',
                child: InkWell(
                  onTap: isInteractive ? onSelectTarget : null,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      isTarget
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: isTarget ? WsColors.primary : Colors.grey.shade600,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                device.formattedCode,
                style: WsTextStyles.h4.copyWith(color: WsColors.dark),
              ),
              const SizedBox(width: 8),
              if (isTarget)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: WsColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Destino',
                    style: WsTextStyles.caption.copyWith(
                      color: WsColors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              else if (showAbsorbCheckbox)
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      identifier:
                          'proto.duplicates.group.$groupId.absorb.${device.deviceCode}',
                      child: InkWell(
                        onTap: isInteractive
                            ? () => onToggleAbsorb(!isAbsorbed)
                            : null,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: isAbsorbed,
                              onChanged: isInteractive
                                  ? (val) => onToggleAbsorb(val ?? false)
                                  : null,
                              visualDensity: VisualDensity.compact,
                            ),
                            Text(
                              'Absorver',
                              style: WsTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Será absorvido',
                    style: WsTextStyles.caption.copyWith(
                      color: Colors.amber.shade900,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          if (device.label != null || device.serialNumber != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (device.label != null)
                  _MetadataPill(icon: Icons.label_outline, text: device.label!),
                if (device.serialNumber != null)
                  _MetadataPill(
                    icon: Icons.qr_code,
                    text: 'S/N: ${device.serialNumber!}',
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          for (var i = 0; i < device.orders.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _OrderSummaryTile(order: device.orders[i]),
          ],
        ],
      ),
    );
  }
}

class _MetadataPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetadataPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.grey.shade700),
          const SizedBox(width: 4),
          Text(
            text,
            style: WsTextStyles.caption.copyWith(color: Colors.grey.shade800),
          ),
        ],
      ),
    );
  }
}

class _OrderSummaryTile extends StatelessWidget {
  final DuplicateOrderMock order;

  const _OrderSummaryTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final outText = order.departureDate != null
        ? 'Saída ${order.departureDate!.formatDate()}'
        : 'Em aberto';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'OS #${order.orderNumber}',
                      style: WsTextStyles.h5.copyWith(color: WsColors.dark),
                    ),
                    StatusCell(
                      status: order.status,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                    ),
                  ],
                ),
                Text(
                  order.budget.toBrCurrency,
                  style: WsTextStyles.h5.copyWith(
                    color: WsColors.secondaryDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            order.problem,
            style: WsTextStyles.body2.copyWith(color: WsColors.dark),
          ),
          const SizedBox(height: 4),
          Text(
            'Entrada ${order.entryDate.formatDate()} · $outText',
            style: WsTextStyles.caption.copyWith(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class _GroupActionsFooter extends StatelessWidget {
  final String groupId;
  final DuplicateGroupResolution resolution;
  final int targetDeviceCode;
  final int absorbedCount;
  final bool canMerge;
  final VoidCallback onMergePressed;
  final VoidCallback onSkipPressed;
  final VoidCallback onUndoPressed;

  const _GroupActionsFooter({
    required this.groupId,
    required this.resolution,
    required this.targetDeviceCode,
    required this.absorbedCount,
    required this.canMerge,
    required this.onMergePressed,
    required this.onSkipPressed,
    required this.onUndoPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (resolution != DuplicateGroupResolution.pending) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Semantics(
            identifier: 'proto.duplicates.group.$groupId.undo',
            child: OutlinedButton.icon(
              onPressed: onUndoPressed,
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('Desfazer decisão'),
            ),
          ),
        ],
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          absorbedCount == 0
              ? 'Selecione ao menos 1 aparelho para absorver em AP-$targetDeviceCode.'
              : 'Destino: AP-$targetDeviceCode · $absorbedCount aparelho(s) selecionado(s) para absorver.',
          style: WsTextStyles.body2.copyWith(color: Colors.grey.shade700),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            Semantics(
              identifier: 'proto.duplicates.group.$groupId.skip',
              child: OutlinedButton.icon(
                onPressed: onSkipPressed,
                icon: const Icon(Icons.call_split, size: 18),
                label: const Text('Pular / Manter separados'),
              ),
            ),
            Semantics(
              identifier: 'proto.duplicates.group.$groupId.merge',
              child: ElevatedButton.icon(
                onPressed: canMerge ? onMergePressed : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: WsColors.primary,
                  foregroundColor: WsColors.onPrimary,
                ),
                icon: const Icon(Icons.merge_type, size: 18),
                label: const Text('Unificar selecionados'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class DuplicateMergeConfirmDialog extends StatelessWidget {
  final String groupId;
  final String customerName;
  final int targetDeviceCode;
  final List<DuplicateDeviceCandidateMock> absorbedDevices;

  const DuplicateMergeConfirmDialog({
    super.key,
    required this.groupId,
    required this.customerName,
    required this.targetDeviceCode,
    required this.absorbedDevices,
  });

  @override
  Widget build(BuildContext context) {
    final movedOrders = absorbedDevices
        .expand((d) => d.orders.map((o) => '#${o.orderNumber}'))
        .toList();
    final removedDevices = absorbedDevices.map((d) => d.formattedCode).toList();

    final ordersLabel = movedOrders.length == 1
        ? 'OS ${movedOrders.first} será movida'
        : 'OS ${movedOrders.join(', ')} serão movidas';
    final removedLabel = removedDevices.length == 1
        ? '${removedDevices.first} será removido'
        : '${removedDevices.join(', ')} serão removidos';

    return AlertDialog(
      title: const Text('Confirmar unificação'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cliente: $customerName',
              style: WsTextStyles.h5.copyWith(color: WsColors.dark),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Text(
                '$ordersLabel para AP-$targetDeviceCode e $removedLabel.',
                style: WsTextStyles.body2.copyWith(
                  color: Colors.amber.shade900,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Todas as OS, problemas, orçamentos e pagamentos serão preservados intactos.',
              style: WsTextStyles.caption.copyWith(color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
      actions: [
        Semantics(
          identifier: 'proto.duplicates.dialog.$groupId.cancel',
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
        ),
        Semantics(
          identifier: 'proto.duplicates.dialog.$groupId.confirm',
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WsColors.primary,
              foregroundColor: WsColors.onPrimary,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirmar unificação'),
          ),
        ),
      ],
    );
  }
}
