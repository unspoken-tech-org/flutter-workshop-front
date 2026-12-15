import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/widgets/duplicate_merge_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';

class DuplicateGroupSessionItem {
  final String id;
  final DuplicateCandidateGroup group;
  final DuplicateGroupResolution resolution;
  final int? targetDeviceId;
  final Set<int> absorbedDeviceIds;
  final String? lastMergeError;

  const DuplicateGroupSessionItem({
    required this.id,
    required this.group,
    this.resolution = DuplicateGroupResolution.pending,
    this.targetDeviceId,
    this.absorbedDeviceIds = const {},
    this.lastMergeError,
  });

  int get oldestDeviceId {
    if (group.devices.isEmpty) return 0;
    return group.devices.map((d) => d.id).reduce((a, b) => a < b ? a : b);
  }

  String get targetDeviceCode {
    final targetId = targetDeviceId ?? oldestDeviceId;
    for (final d in group.devices) {
      if (d.id == targetId) return d.code;
    }
    return 'AP-$targetId';
  }

  DuplicateGroupSessionItem copyWith({
    DuplicateGroupResolution? resolution,
    int? targetDeviceId,
    Set<int>? absorbedDeviceIds,
    String? lastMergeError,
    bool clearError = false,
  }) {
    return DuplicateGroupSessionItem(
      id: id,
      group: group,
      resolution: resolution ?? this.resolution,
      targetDeviceId: targetDeviceId ?? this.targetDeviceId,
      absorbedDeviceIds: absorbedDeviceIds ?? this.absorbedDeviceIds,
      lastMergeError: clearError
          ? null
          : (lastMergeError ?? this.lastMergeError),
    );
  }
}

class DuplicateGroupCard extends StatefulWidget {
  final DuplicateGroupSessionItem item;
  final bool isMerging;
  final void Function(int targetDeviceId, Set<int> absorbedDeviceIds)
  onMergeConfirmed;
  final VoidCallback onSkip;
  final VoidCallback onUndo;

  const DuplicateGroupCard({
    super.key,
    required this.item,
    this.isMerging = false,
    required this.onMergeConfirmed,
    required this.onSkip,
    required this.onUndo,
  });

  @override
  State<DuplicateGroupCard> createState() => _DuplicateGroupCardState();
}

class _DuplicateGroupCardState extends State<DuplicateGroupCard> {
  late int _targetDeviceId;
  late Set<int> _absorbedDeviceIds;

  @override
  void initState() {
    super.initState();
    _syncSelectionFromItem();
  }

  @override
  void didUpdateWidget(covariant DuplicateGroupCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.resolution != widget.item.resolution) {
      _syncSelectionFromItem();
    }
  }

  void _syncSelectionFromItem() {
    final group = widget.item.group;
    _targetDeviceId = widget.item.targetDeviceId ?? widget.item.oldestDeviceId;
    if (widget.item.absorbedDeviceIds.isNotEmpty) {
      _absorbedDeviceIds = {...widget.item.absorbedDeviceIds};
    } else {
      _absorbedDeviceIds = group.devices
          .map((d) => d.id)
          .where((id) => id != _targetDeviceId)
          .toSet();
    }
  }

  String _codeForId(int id) {
    for (final d in widget.item.group.devices) {
      if (d.id == id) return d.code;
    }
    return 'AP-$id';
  }

  void _selectTarget(int newTarget) {
    setState(() {
      final previousTarget = _targetDeviceId;
      _targetDeviceId = newTarget;
      _absorbedDeviceIds.remove(newTarget);
      if (widget.item.group.devices.length == 2) {
        _absorbedDeviceIds.add(previousTarget);
      }
    });
  }

  void _toggleAbsorb(int deviceId, bool selected) {
    setState(() {
      if (selected) {
        _absorbedDeviceIds.add(deviceId);
      } else {
        _absorbedDeviceIds.remove(deviceId);
      }
    });
  }

  Future<void> _openConfirmDialog() async {
    final group = widget.item.group;
    final absorbedDevices = group.devices
        .where((d) => _absorbedDeviceIds.contains(d.id))
        .toList();
    if (absorbedDevices.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => DuplicateMergeConfirmDialog(
        groupId: widget.item.id,
        customerName: group.customerName,
        targetDeviceCode: _codeForId(_targetDeviceId),
        absorbedDevices: absorbedDevices,
      ),
    );

    if (confirmed == true && mounted) {
      widget.onMergeConfirmed(_targetDeviceId, {..._absorbedDeviceIds});
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.item.group;
    final resolution = widget.item.resolution;
    final isPending = resolution == DuplicateGroupResolution.pending;
    final hasMultiAbsorbChoice = group.devices.length >= 3;
    final canMerge =
        isPending && _absorbedDeviceIds.isNotEmpty && !widget.isMerging;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: switch (resolution) {
            DuplicateGroupResolution.pending => WsColors.border,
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
                          child: DuplicateDeviceCandidateCard(
                            groupId: widget.item.id,
                            device: group.devices[i],
                            isTarget: group.devices[i].id == _targetDeviceId,
                            isAbsorbed: _absorbedDeviceIds.contains(
                              group.devices[i].id,
                            ),
                            showAbsorbCheckbox: hasMultiAbsorbChoice,
                            isInteractive: isPending && !widget.isMerging,
                            onSelectTarget: () =>
                                _selectTarget(group.devices[i].id),
                            onToggleAbsorb: (checked) =>
                                _toggleAbsorb(group.devices[i].id, checked),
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
                    DuplicateDeviceCandidateCard(
                      groupId: widget.item.id,
                      device: group.devices[i],
                      isTarget: group.devices[i].id == _targetDeviceId,
                      isAbsorbed: _absorbedDeviceIds.contains(
                        group.devices[i].id,
                      ),
                      showAbsorbCheckbox: hasMultiAbsorbChoice,
                      isInteractive: isPending && !widget.isMerging,
                      onSelectTarget: () => _selectTarget(group.devices[i].id),
                      onToggleAbsorb: (checked) =>
                          _toggleAbsorb(group.devices[i].id, checked),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          if (widget.item.lastMergeError != null) ...[
            _MergeConflictErrorBanner(message: widget.item.lastMergeError!),
            const SizedBox(height: 12),
          ],
          _GroupActionsFooter(
            groupId: widget.item.id,
            resolution: resolution,
            targetDeviceCode: _codeForId(_targetDeviceId),
            absorbedCount: _absorbedDeviceIds.length,
            canMerge: canMerge,
            onMergePressed: () => unawaited(_openConfirmDialog()),
            onSkipPressed: widget.onSkip,
            onUndoPressed: widget.onUndo,
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final DuplicateGroupSessionItem item;

  const _GroupHeader({required this.item});

  @override
  Widget build(BuildContext context) {
    final group = item.group;
    final colorsText = group.colors
        .map((c) => c.name.capitalizeFirst)
        .join('/');
    final deviceName = group.displayDeviceName.capitalizeAllWords;
    final deviceSummary = colorsText.isEmpty
        ? deviceName
        : '$deviceName · $colorsText';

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
                Flexible(
                  child: Text(
                    group.customerName.capitalizeAllWords,
                    style: WsTextStyles.h3.copyWith(color: WsColors.dark),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.devices_other_outlined,
                  size: 16,
                  color: WsColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    deviceSummary,
                    style: WsTextStyles.subtitle2.copyWith(
                      color: WsColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
  final DuplicateGroupSessionItem item;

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
        ? 'Unificado em ${item.targetDeviceCode}'
        : 'Pulado nesta sessão';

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

class DuplicateDeviceCandidateCard extends StatelessWidget {
  final String groupId;
  final CustomerDeviceSummary device;
  final bool isTarget;
  final bool isAbsorbed;
  final bool showAbsorbCheckbox;
  final bool isInteractive;
  final VoidCallback onSelectTarget;
  final ValueChanged<bool> onToggleAbsorb;

  const DuplicateDeviceCandidateCard({
    super.key,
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
        : const BorderSide(color: WsColors.border);

    final bgColor = isTarget
        ? WsColors.primaryTint
        : isAbsorbed
        ? Colors.amber.shade50
        : WsColors.surface;

    final hasLabel = device.label != null && device.label!.trim().isNotEmpty;
    final hasSerial =
        device.serialNumber != null && device.serialNumber!.trim().isNotEmpty;
    final lastOrder = device.lastOrder;

    return HoverableCard(
      onTap: isInteractive ? onSelectTarget : null,
      color: bgColor,
      borderSide: borderSide,
      elevation: 0,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                identifier: 'duplicates.group.$groupId.target.${device.id}',
                button: true,
                child: InkWell(
                  onTap: isInteractive ? onSelectTarget : null,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      isTarget
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: isTarget
                          ? WsColors.primary
                          : WsColors.textSecondary,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              WsDeviceCodeBadge(code: device.code),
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
                          'duplicates.group.$groupId.absorb.${device.id}',
                      button: true,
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
          if (hasLabel || hasSerial) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (hasLabel)
                  _MetadataPill(icon: Icons.label_outline, text: device.label!),
                if (hasSerial)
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
          if (lastOrder != null) ...[
            OrderStatusStripeCard(
              semanticsId: 'duplicates.order.${lastOrder.id}',
              orderNumber: lastOrder.id,
              status: lastOrder.status,
              problem: lastOrder.problem,
              entryDate: lastOrder.entryDate,
              departureDate: lastOrder.departureDate,
              value: lastOrder.serviceValue + lastOrder.budgetFee,
              hasUrgency: lastOrder.urgency,
              isRevision: lastOrder.revision,
              onTap: () => unawaited(
                WsNavigator.pushServiceOrderDetails(context, lastOrder.id),
              ),
            ),
            if (device.orderCount > 1) ...[
              const SizedBox(height: 6),
              Text(
                '+ ${device.orderCount - 1} outra(s) OS neste aparelho',
                style: WsTextStyles.caption.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ] else
            Text(
              '${device.orderCount} OS registrada(s)',
              style: WsTextStyles.caption.copyWith(
                color: WsColors.textSecondary,
              ),
            ),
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
        border: Border.all(color: WsColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: WsColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: WsTextStyles.caption.copyWith(color: WsColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _GroupActionsFooter extends StatelessWidget {
  final String groupId;
  final DuplicateGroupResolution resolution;
  final String targetDeviceCode;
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
    if (resolution == DuplicateGroupResolution.skipped) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Semantics(
            identifier: 'duplicates.group.$groupId.undo',
            button: true,
            child: OutlinedButton.icon(
              onPressed: onUndoPressed,
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('Desfazer decisão'),
            ),
          ),
        ],
      );
    }

    if (resolution == DuplicateGroupResolution.merged) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          absorbedCount == 0
              ? 'Selecione ao menos 1 aparelho para absorver em $targetDeviceCode.'
              : 'Destino: $targetDeviceCode · $absorbedCount aparelho(s) selecionado(s) para absorver.',
          style: WsTextStyles.body2.copyWith(color: WsColors.textSecondary),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            Semantics(
              identifier: 'duplicates.group.$groupId.skip',
              button: true,
              child: Tooltip(
                message: 'Oculta apenas nesta sessão (volta ao recarregar)',
                child: OutlinedButton.icon(
                  onPressed: onSkipPressed,
                  icon: const Icon(Icons.schedule, size: 18),
                  label: const Text('Pular por agora'),
                ),
              ),
            ),
            Semantics(
              identifier: 'duplicates.group.$groupId.merge',
              button: true,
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
  final String targetDeviceCode;
  final List<CustomerDeviceSummary> absorbedDevices;

  const DuplicateMergeConfirmDialog({
    super.key,
    required this.groupId,
    required this.customerName,
    required this.targetDeviceCode,
    required this.absorbedDevices,
  });

  @override
  Widget build(BuildContext context) {
    final totalOrders = absorbedDevices.fold<int>(
      0,
      (sum, d) => sum + d.orderCount,
    );
    final removedDevices = absorbedDevices.map((d) => d.code).toList();

    final ordersLabel = totalOrders == 1
        ? '1 OS será movida'
        : '$totalOrders OS serão movidas';
    final removedLabel = removedDevices.length == 1
        ? '${removedDevices.first} será removido'
        : '${removedDevices.join(', ')} serão removidos';

    return WsDialog(
      title: 'Confirmar unificação',
      subtitle: 'Cliente: ${customerName.capitalizeAllWords}',
      icon: Icons.call_merge,
      semanticsPrefix: 'duplicates.dialog.$groupId',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Text(
              '$ordersLabel para $targetDeviceCode e $removedLabel.',
              style: WsTextStyles.body2.copyWith(
                color: Colors.amber.shade900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Todas as OS, problemas, orçamentos e pagamentos serão preservados intactos. '
            'Campos vazios no destino (etiqueta, S/N e observações) serão copiados do(s) aparelho(s) absorvido(s).',
            style: WsTextStyles.caption.copyWith(color: WsColors.textSecondary),
          ),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'duplicates.dialog.$groupId.cancel',
        onPressed: () => Navigator.of(context).pop(false),
      ),
      primaryAction: WsDialogAction(
        label: 'Confirmar unificação',
        semanticsIdentifier: 'duplicates.dialog.$groupId.confirm',
        onPressed: () => Navigator.of(context).pop(true),
      ),
    );
  }
}

class _MergeConflictErrorBanner extends StatelessWidget {
  final String message;

  const _MergeConflictErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: Colors.red.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: WsTextStyles.body2.copyWith(
                color: Colors.red.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
