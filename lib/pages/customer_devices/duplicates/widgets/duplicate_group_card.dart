import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/widgets/duplicate_merge_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:material_symbols_icons/symbols.dart';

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

  /// Notifica a seleção local (destino/absorver) para o pai guardá-la na
  /// sessão; assim ela sobrevive à troca de layout desktop/mobile.
  final void Function(int targetDeviceId, Set<int> absorbedDeviceIds)?
  onSelectionChanged;
  final VoidCallback onSkip;
  final VoidCallback onUndo;

  const DuplicateGroupCard({
    super.key,
    required this.item,
    this.isMerging = false,
    required this.onMergeConfirmed,
    required this.onSkip,
    required this.onUndo,
    this.onSelectionChanged,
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
    widget.onSelectionChanged?.call(_targetDeviceId, {..._absorbedDeviceIds});
  }

  void _toggleAbsorb(int deviceId, bool selected) {
    setState(() {
      if (selected) {
        _absorbedDeviceIds.add(deviceId);
      } else {
        _absorbedDeviceIds.remove(deviceId);
      }
    });
    widget.onSelectionChanged?.call(_targetDeviceId, {..._absorbedDeviceIds});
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
    final isMobile = MediaQuery.sizeOf(context).width < 800;
    final borderColor = switch (resolution) {
      DuplicateGroupResolution.pending => WsColors.border,
      DuplicateGroupResolution.merged => WsColors.success.withValues(
        alpha: 0.6,
      ),
      DuplicateGroupResolution.skipped => WsColors.warning.withValues(
        alpha: 0.6,
      ),
    };

    if (isMobile) {
      return _buildMobile(
        group: group,
        resolution: resolution,
        isPending: isPending,
        hasMultiAbsorbChoice: hasMultiAbsorbChoice,
        canMerge: canMerge,
        borderColor: borderColor,
      );
    }

    final compact = MediaQuery.sizeOf(context).width < 640;

    final devicesGrid = LayoutBuilder(
      builder: (context, constraints) {
        final deviceCount = group.devices.length;
        final isWide = constraints.maxWidth >= 700;
        if (isWide && deviceCount > 1) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < deviceCount; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  Expanded(
                    child: _candidate(
                      group.devices[i],
                      hasMultiAbsorbChoice,
                      isPending,
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < deviceCount; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _candidate(group.devices[i], hasMultiAbsorbChoice, isPending),
            ],
          ],
        );
      },
    );

    return WsCard(
      padding: EdgeInsets.all(compact ? 20 : 24),
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GroupHeader(item: widget.item),
          const SizedBox(height: 16),
          devicesGrid,
          if (widget.item.lastMergeError != null) ...[
            const SizedBox(height: 16),
            _MergeConflictErrorBanner(message: widget.item.lastMergeError!),
          ],
          if (resolution != DuplicateGroupResolution.merged) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.only(top: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: WsColors.border)),
              ),
              child: _GroupActionsFooter(
                groupId: widget.item.id,
                resolution: resolution,
                targetDeviceCode: _codeForId(_targetDeviceId),
                absorbedCount: _absorbedDeviceIds.length,
                canMerge: canMerge,
                onMergePressed: () => unawaited(_openConfirmDialog()),
                onSkipPressed: widget.onSkip,
                onUndoPressed: widget.onUndo,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobile({
    required DuplicateCandidateGroup group,
    required DuplicateGroupResolution resolution,
    required bool isPending,
    required bool hasMultiAbsorbChoice,
    required bool canMerge,
    required Color borderColor,
  }) {
    return WsCard(
      padding: const EdgeInsets.all(16),
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _MobileGroupHeader(item: widget.item),
          if (isPending)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final device in group.devices)
                  _candidate(device, hasMultiAbsorbChoice, isPending),
              ],
            )
          else
            _MobileResolvedDevices(item: widget.item),
          if (widget.item.lastMergeError != null)
            _MergeConflictErrorBanner(message: widget.item.lastMergeError!),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: WsColors.border)),
            ),
            child: _MobileGroupActionsFooter(
              groupId: widget.item.id,
              resolution: resolution,
              targetDeviceCode: _codeForId(_targetDeviceId),
              absorbedCount: _absorbedDeviceIds.length,
              canMerge: canMerge,
              onMergePressed: () => unawaited(_openConfirmDialog()),
              onSkipPressed: widget.onSkip,
              onUndoPressed: widget.onUndo,
            ),
          ),
        ],
      ),
    );
  }

  Widget _candidate(
    CustomerDeviceSummary device,
    bool hasMultiAbsorbChoice,
    bool isPending,
  ) {
    return DuplicateDeviceCandidateCard(
      groupId: widget.item.id,
      device: device,
      isTarget: device.id == _targetDeviceId,
      isAbsorbed: _absorbedDeviceIds.contains(device.id),
      showAbsorbCheckbox: hasMultiAbsorbChoice,
      isInteractive: isPending && !widget.isMerging,
      onSelectTarget: () => _selectTarget(device.id),
      onToggleAbsorb: (checked) => _toggleAbsorb(device.id, checked),
    );
  }
}

class _MobileGroupHeader extends StatelessWidget {
  final DuplicateGroupSessionItem item;

  const _MobileGroupHeader({required this.item});

  @override
  Widget build(BuildContext context) {
    final group = item.group;
    final colorsText = group.colors
        .map((c) => c.name.capitalizeFirst)
        .join('/');
    final deviceSummary = colorsText.isEmpty
        ? group.displayDeviceName
        : '${group.displayDeviceName} · $colorsText';
    final titleStyle = item.resolution == DuplicateGroupResolution.pending
        ? WsTextStyles.headlineMd
        : WsTextStyles.titleSm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(
          group.customerName.capitalizeAllWords,
          style: titleStyle.copyWith(color: WsColors.textPrimary),
        ),
        Text(
          deviceSummary,
          style: WsTextStyles.bodySm.copyWith(
            color: WsColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            const _PassagesBadge(),
            if (item.resolution != DuplicateGroupResolution.pending)
              _ResolutionBadge(item: item),
          ],
        ),
      ],
    );
  }
}

class _MobileResolvedDevices extends StatelessWidget {
  final DuplicateGroupSessionItem item;

  const _MobileResolvedDevices({required this.item});

  @override
  Widget build(BuildContext context) {
    final isMerged = item.resolution == DuplicateGroupResolution.merged;
    final targetId = item.targetDeviceId ?? item.oldestDeviceId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final device in item.group.devices)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: WsColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(WsRadius.sm),
              border: Border.all(color: WsColors.border),
            ),
            child: Row(
              spacing: 8,
              children: [
                Text(
                  device.code,
                  style: WsTextStyles.monoMd.copyWith(
                    fontSize: 14,
                    height: 20 / 14,
                    color: WsColors.textPrimary,
                  ),
                ),
                Expanded(
                  child: Text(
                    isMerged
                        ? (device.id == targetId ? 'Destino' : 'Absorvido')
                        : '${device.orderCount} OS',
                    textAlign: TextAlign.end,
                    style: WsTextStyles.labelMd.copyWith(
                      color: WsColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MobileGroupActionsFooter extends StatelessWidget {
  final String groupId;
  final DuplicateGroupResolution resolution;
  final String targetDeviceCode;
  final int absorbedCount;
  final bool canMerge;
  final VoidCallback onMergePressed;
  final VoidCallback onSkipPressed;
  final VoidCallback onUndoPressed;

  const _MobileGroupActionsFooter({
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
    if (resolution == DuplicateGroupResolution.merged ||
        resolution == DuplicateGroupResolution.skipped) {
      return SizedBox(
        width: double.infinity,
        child: Semantics(
          identifier: 'duplicates.group.$groupId.undo',
          button: true,
          child: OutlinedButton.icon(
            onPressed: onUndoPressed,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              foregroundColor: WsColors.textPrimary,
              backgroundColor: WsColors.surface,
              side: const BorderSide(color: WsColors.border),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
              ),
              textStyle: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            icon: const Icon(Symbols.undo, size: 18),
            label: const Text('Desfazer decisão'),
          ),
        ),
      );
    }

    final summary = absorbedCount == 0
        ? Text(
            'Selecione ao menos 1 aparelho para absorver em $targetDeviceCode.',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          )
        : Text.rich(
            TextSpan(
              style: WsTextStyles.bodySm.copyWith(
                color: WsColors.textSecondary,
              ),
              children: [
                const TextSpan(text: 'Destino: '),
                TextSpan(
                  text: targetDeviceCode,
                  style: const TextStyle(
                    fontFamily: WsFonts.mono,
                    fontWeight: FontWeight.w600,
                    color: WsColors.textPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                TextSpan(
                  text:
                      ' · $absorbedCount aparelho(s) selecionado(s) para absorver.',
                ),
              ],
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        summary,
        SizedBox(
          width: double.infinity,
          child: Semantics(
            identifier: 'duplicates.group.$groupId.merge',
            button: true,
            child: FilledButton.icon(
              onPressed: canMerge ? onMergePressed : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                textStyle: WsTextStyles.bodyMd.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
                ),
              ),
              icon: const Icon(Symbols.merge, size: 18),
              label: const Text('Unificar selecionados'),
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: Semantics(
            identifier: 'duplicates.group.$groupId.skip',
            button: true,
            child: Tooltip(
              message: 'Oculta apenas nesta sessão (volta ao recarregar)',
              child: TextButton(
                onPressed: onSkipPressed,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  foregroundColor: WsColors.textSecondary,
                  textStyle: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(WsRadius.sm),
                    ),
                  ),
                ),
                child: const Text('Pular por agora'),
              ),
            ),
          ),
        ),
      ],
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
    final deviceSummary = colorsText.isEmpty
        ? group.displayDeviceName
        : '${group.displayDeviceName} · $colorsText';

    return LayoutBuilder(
      builder: (context, constraints) {
        final showBullet = constraints.maxWidth >= 640;
        final titleTexts = Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 2,
          children: [
            Text(
              group.customerName.capitalizeAllWords,
              style: WsTextStyles.headlineMd.copyWith(
                color: WsColors.textPrimary,
              ),
            ),
            if (showBullet)
              Text(
                '•',
                style: WsTextStyles.bodyMd.copyWith(color: WsColors.textMuted),
              ),
            Text(
              deviceSummary,
              style: WsTextStyles.bodyMd.copyWith(
                color: WsColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );

        final badges = Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            const _PassagesBadge(),
            if (item.resolution != DuplicateGroupResolution.pending)
              _ResolutionBadge(item: item),
          ],
        );

        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [titleTexts, badges],
        );
      },
    );
  }
}

class _PassagesBadge extends StatelessWidget {
  const _PassagesBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: WsColors.successTint,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          const Icon(Symbols.check_circle, size: 14, color: WsColors.success),
          Flexible(
            child: Text(
              'Passagens sem sobreposição',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(color: WsColors.success),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResolutionBadge extends StatelessWidget {
  final DuplicateGroupSessionItem item;

  const _ResolutionBadge({required this.item});

  @override
  Widget build(BuildContext context) {
    final isMerged = item.resolution == DuplicateGroupResolution.merged;
    final label = isMerged
        ? 'Unificado em ${item.targetDeviceCode}'
        : 'Pulado nesta sessão';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: isMerged ? WsColors.successTint : WsColors.warningTint,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Text(
        label,
        style: WsTextStyles.labelMd.copyWith(
          color: isMerged ? WsColors.success : WsColors.warning,
          fontFamily: isMerged ? WsFonts.mono : null,
          letterSpacing: isMerged ? 0 : null,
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
    final borderColor = isTarget
        ? WsColors.primary
        : isAbsorbed
        ? WsColors.warning.withValues(alpha: 0.4)
        : WsColors.border;
    final bgColor = isTarget
        ? WsColors.primaryTint.withValues(alpha: 0.4)
        : isAbsorbed
        ? WsColors.warningTint
        : WsColors.surface;

    final hasLabel = device.label != null && device.label!.trim().isNotEmpty;
    final hasSerial =
        device.serialNumber != null && device.serialNumber!.trim().isNotEmpty;
    final lastOrder = device.lastOrder;
    final compact = MediaQuery.sizeOf(context).width < 800;

    return Material(
      color: bgColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
        side: BorderSide(color: borderColor, width: 1.5),
      ),
      child: InkWell(
        mouseCursor: isInteractive
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onTap: isInteractive ? onSelectTarget : null,
        hoverColor: WsColors.primaryOverlay,
        splashColor: WsColors.primaryOverlay,
        highlightColor: WsColors.primaryOverlay,
        child: Padding(
          padding: EdgeInsets.all(compact ? 14 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Semantics(
                        identifier:
                            'duplicates.group.$groupId.target.${device.id}',
                        button: true,
                        child: WsTouchTarget(
                          child: InkWell(
                            mouseCursor: isInteractive
                                ? SystemMouseCursors.click
                                : MouseCursor.defer,
                            onTap: isInteractive ? onSelectTarget : null,
                            borderRadius: BorderRadius.circular(WsRadius.pill),
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                isTarget
                                    ? Symbols.radio_button_checked
                                    : Symbols.radio_button_unchecked,
                                size: 20,
                                color: isTarget
                                    ? WsColors.primary
                                    : WsColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        device.code,
                        style: WsTextStyles.monoMd.copyWith(
                          fontSize: 14,
                          height: 20 / 14,
                          color: WsColors.textPrimary,
                        ),
                      ),
                      if (isTarget) ...[
                        const SizedBox(width: 2),
                        const _RoleBadge(target: true, absorbed: true),
                      ] else if (isAbsorbed) ...[
                        const SizedBox(width: 2),
                        const _RoleBadge(target: false, absorbed: true),
                      ],
                    ],
                  ),
                  if (!isTarget && showAbsorbCheckbox)
                    _AbsorbToggle(
                      semanticsId:
                          'duplicates.group.$groupId.absorb.${device.id}',
                      selected: isAbsorbed,
                      enabled: isInteractive,
                      onToggle: () => onToggleAbsorb(!isAbsorbed),
                    ),
                ],
              ),
              if (hasLabel || hasSerial) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (hasLabel)
                      _MetadataPill(icon: Symbols.label, text: device.label!),
                    if (hasSerial)
                      _MetadataPill(
                        icon: Symbols.qr_code,
                        text: 'S/N: ${device.serialNumber!}',
                        mono: true,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (lastOrder != null) ...[
                WsOrderCard(
                  semanticsId: 'duplicates.order.${lastOrder.id}',
                  orderNumber: lastOrder.id,
                  status: lastOrder.status,
                  problem: lastOrder.problem,
                  entryDate: lastOrder.entryDate,
                  departureDate: lastOrder.departureDate,
                  hasUrgency: lastOrder.urgency,
                  isRevision: lastOrder.revision,
                  showCustomer: false,
                  showDevice: false,
                  showChevron: true,
                  compact: compact,
                  trailingValue: lastOrder.serviceValue + lastOrder.budgetFee,
                  onTap: () => unawaited(
                    WsNavigator.pushServiceOrderDetails(context, lastOrder.id),
                  ),
                ),
                if (device.orderCount > 1) ...[
                  const SizedBox(height: 12),
                  Text(
                    '+ ${device.orderCount - 1} outra(s) OS neste aparelho',
                    style: WsTextStyles.labelMd.copyWith(
                      color: WsColors.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ] else
                Text(
                  '${device.orderCount} OS registrada(s)',
                  style: WsTextStyles.labelMd.copyWith(
                    color: WsColors.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final bool target;
  final bool absorbed;

  const _RoleBadge({required this.target, required this.absorbed});

  @override
  Widget build(BuildContext context) {
    if (target) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: WsColors.primary,
          borderRadius: BorderRadius.circular(WsRadius.pill),
        ),
        child: Text(
          'Destino',
          style: WsTextStyles.labelMd.copyWith(color: WsColors.onPrimary),
        ),
      );
    }
    if (!absorbed) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(color: WsColors.warning.withValues(alpha: 0.3)),
      ),
      child: Text(
        'Será absorvido',
        style: WsTextStyles.labelMd.copyWith(color: WsColors.warning),
      ),
    );
  }
}

class _AbsorbToggle extends StatelessWidget {
  final String semanticsId;
  final bool selected;
  final bool enabled;
  final VoidCallback onToggle;

  const _AbsorbToggle({
    required this.semanticsId,
    required this.selected,
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsId,
      button: true,
      checked: selected,
      child: WsTouchTarget(
        child: InkWell(
          mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          onTap: enabled ? onToggle : null,
          borderRadius: BorderRadius.circular(WsRadius.xs),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: selected ? WsColors.warning : WsColors.surface,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: selected
                          ? WsColors.warning
                          : WsColors.borderStrong,
                      width: 1.5,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Symbols.check,
                          size: 12,
                          color: WsColors.onPrimary,
                        )
                      : null,
                ),
                Text(
                  'Absorver',
                  style: WsTextStyles.labelMd.copyWith(
                    color: selected ? WsColors.textPrimary : WsColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetadataPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool mono;

  const _MetadataPill({
    required this.icon,
    required this.text,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = WsTextStyles.labelMd.copyWith(
      color: mono ? WsColors.textSecondary : WsColors.textPrimary,
      fontFamily: mono ? WsFonts.mono : null,
      fontWeight: mono ? FontWeight.w500 : null,
      letterSpacing: mono ? 0 : null,
      fontFeatures: mono ? const [FontFeature.tabularFigures()] : null,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.xs),
        border: Border.all(color: WsColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 14, color: WsColors.textMuted),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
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
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 32),
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                foregroundColor: WsColors.textPrimary,
                side: const BorderSide(color: WsColors.border),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
                ),
              ),
              icon: const Icon(Symbols.undo, size: 16),
              label: const Text('Desfazer decisão'),
            ),
          ),
        ],
      );
    }

    if (resolution == DuplicateGroupResolution.merged) {
      return const SizedBox.shrink();
    }

    final summary = absorbedCount == 0
        ? Text(
            'Selecione ao menos 1 aparelho para absorver em $targetDeviceCode.',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          )
        : Text.rich(
            TextSpan(
              style: WsTextStyles.bodySm.copyWith(
                color: WsColors.textSecondary,
              ),
              children: [
                const TextSpan(text: 'Destino: '),
                TextSpan(
                  text: targetDeviceCode,
                  style: const TextStyle(
                    fontFamily: WsFonts.mono,
                    fontWeight: FontWeight.w600,
                    color: WsColors.textPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                TextSpan(
                  text:
                      ' · $absorbedCount aparelho(s) selecionado(s) para absorver.',
                ),
              ],
            ),
          );

    final buttons = Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        Semantics(
          identifier: 'duplicates.group.$groupId.skip',
          button: true,
          child: Tooltip(
            message: 'Oculta apenas nesta sessão (volta ao recarregar)',
            child: OutlinedButton(
              onPressed: onSkipPressed,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 34),
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                foregroundColor: WsColors.textPrimary,
                side: const BorderSide(color: WsColors.border),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
                ),
              ),
              child: const Text('Pular por agora'),
            ),
          ),
        ),
        Semantics(
          identifier: 'duplicates.group.$groupId.merge',
          button: true,
          child: FilledButton.icon(
            onPressed: canMerge ? onMergePressed : null,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: const Size(0, 34),
              textStyle: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w500,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
              ),
            ),
            icon: const Icon(Symbols.merge, size: 16),
            label: const Text('Unificar selecionados'),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [summary, buttons],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 12,
          children: [
            Expanded(child: summary),
            buttons,
          ],
        );
      },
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
      icon: Symbols.call_merge,
      semanticsPrefix: 'duplicates.dialog.$groupId',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: WsColors.warningTint,
              borderRadius: BorderRadius.circular(WsRadius.sm),
              border: Border.all(color: WsColors.warningBorder),
            ),
            child: Text(
              '$ordersLabel para $targetDeviceCode e $removedLabel.',
              style: WsTextStyles.bodyMd.copyWith(
                color: WsColors.warningText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Todas as OS, problemas, orçamentos e pagamentos serão preservados intactos. '
            'Campos vazios no destino (etiqueta, S/N e observações) serão copiados do(s) aparelho(s) absorvido(s).',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: WsColors.dangerTint,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.dangerBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Symbols.error_outline,
              size: 16,
              color: WsColors.danger,
            ),
          ),
          Expanded(
            child: Text(
              message,
              style: WsTextStyles.bodySm.copyWith(color: WsColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}
