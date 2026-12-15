import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:material_symbols_icons/symbols.dart';

enum DuplicateNoticeAction { unify, dismiss }

class CustomerDuplicateGroup {
  final String signature;
  final List<CustomerDeviceSummary> devices;

  const CustomerDuplicateGroup({
    required this.signature,
    required this.devices,
  });

  String get title => devices.first.displayName;
  String get colors => devices.first.colors.map((c) => c.name).join('/');

  static List<CustomerDuplicateGroup> fromDevices(
    List<CustomerDeviceSummary> devices,
  ) {
    final byId = {for (final d in devices) d.id: d};
    final visited = <int>{};
    final groups = <CustomerDuplicateGroup>[];

    for (final device in devices) {
      if (device.duplicateCandidateIds.isEmpty || visited.contains(device.id)) {
        continue;
      }
      final componentIds = <int>{device.id};
      final queue = <int>[device.id];
      while (queue.isNotEmpty) {
        final currentId = queue.removeLast();
        final current = byId[currentId];
        if (current == null) continue;
        for (final candId in current.duplicateCandidateIds) {
          if (byId.containsKey(candId) && componentIds.add(candId)) {
            queue.add(candId);
          }
        }
      }
      visited.addAll(componentIds);
      final groupDevices = componentIds.map((id) => byId[id]!).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      if (groupDevices.length >= 2) {
        final signature = groupDevices.map((d) => d.id).join('-');
        groups.add(
          CustomerDuplicateGroup(signature: signature, devices: groupDevices),
        );
      }
    }
    return groups;
  }
}

/// Pílula de aviso de duplicados (chip de grupo ou fallback de contagem).
class DuplicateNoticePill extends StatelessWidget {
  final String semanticsIdentifier;
  final String label;
  final String? actionLabel;
  final VoidCallback onTap;

  const DuplicateNoticePill({
    super.key,
    required this.semanticsIdentifier,
    required this.label,
    this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = WsTextStyles.labelMd.copyWith(color: WsColors.warning);
    final action = actionLabel;
    return Semantics(
      identifier: semanticsIdentifier,
      button: true,
      child: WsTouchTarget(
        child: Material(
          color: WsColors.warningTint,
          clipBehavior: Clip.antiAlias,
          shape: StadiumBorder(
            side: BorderSide(color: WsColors.warning.withValues(alpha: 0.25)),
          ),
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            customBorder: const StadiumBorder(),
            hoverColor: WsColors.warning.withValues(alpha: 0.08),
            splashColor: WsColors.warning.withValues(alpha: 0.12),
            highlightColor: WsColors.warning.withValues(alpha: 0.08),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Symbols.merge, size: 14, color: WsColors.warning),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 2,
                      children: [
                        Text(label, style: textStyle),
                        if (action != null)
                          Text(
                            action,
                            style: textStyle.copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: WsColors.warning,
                            ),
                          ),
                      ],
                    ),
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

/// Aviso discreto de possíveis duplicados: um chip no cabeçalho da lista de
/// aparelhos. O detalhe e as ações (unificar / dispensar) ficam num diálogo.
class DuplicateNoticeChip extends StatelessWidget {
  final List<CustomerDuplicateGroup> groups;
  final ValueChanged<CustomerDuplicateGroup> onUnify;
  final ValueChanged<CustomerDuplicateGroup> onDismiss;
  final VoidCallback? onOpenAllDuplicates;

  const DuplicateNoticeChip({
    super.key,
    required this.groups,
    required this.onUnify,
    required this.onDismiss,
    this.onOpenAllDuplicates,
  });

  Future<void> _open(BuildContext context) async {
    final result =
        await showDialog<(CustomerDuplicateGroup, DuplicateNoticeAction)>(
          context: context,
          builder: (_) => _DuplicatesDialog(
            groups: groups,
            onOpenAllDuplicates: onOpenAllDuplicates,
          ),
        );
    if (result == null) return;
    final (group, action) = result;
    switch (action) {
      case DuplicateNoticeAction.unify:
        onUnify(group);
      case DuplicateNoticeAction.dismiss:
        onDismiss(group);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = groups.length;
    final label = n == 1 ? '1 possível duplicado' : '$n possíveis duplicados';
    return DuplicateNoticePill(
      semanticsIdentifier: 'customerDetail.duplicatesChip',
      label: label,
      actionLabel: '· Revisar',
      onTap: () => unawaited(_open(context)),
    );
  }
}

class _DuplicatesDialog extends StatelessWidget {
  final List<CustomerDuplicateGroup> groups;
  final VoidCallback? onOpenAllDuplicates;

  const _DuplicatesDialog({required this.groups, this.onOpenAllDuplicates});

  @override
  Widget build(BuildContext context) {
    final openAll = onOpenAllDuplicates;

    return WsDialog(
      title: 'Possíveis duplicados',
      subtitle: groups.length == 1
          ? '1 grupo encontrado'
          : '${groups.length} grupos encontrados',
      icon: Symbols.merge,
      tone: WsDialogTone.warning,
      size: WsDialogSize.md,
      showClose: false,
      semanticsPrefix: 'customerDetail.duplicatesDialog',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.md,
        children: [
          Text(
            'Avisos pulados valem apenas nesta sessão e voltam a aparecer ao recarregar a página.',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
          for (final g in groups) _DuplicateGroupTile(group: g),
        ],
      ),
      secondaryAction: openAll == null
          ? null
          : WsDialogAction(
              label: 'Ver todos os duplicados',
              semanticsIdentifier: 'customerDetail.duplicatesDialog.openAll',
              onPressed: () {
                Navigator.of(context).pop();
                openAll();
              },
            ),
      primaryAction: WsDialogAction(
        label: 'Fechar',
        semanticsIdentifier: 'customerDetail.duplicatesDialog.close',
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _DuplicateGroupTile extends StatelessWidget {
  final CustomerDuplicateGroup group;

  const _DuplicateGroupTile({required this.group});

  @override
  Widget build(BuildContext context) {
    final codesText = group.devices
        .map((d) => '${d.code} (${d.orderCount} OS)')
        .join('  •  ');
    final firstCode = group.devices.first.code;
    final title = group.colors.isEmpty
        ? group.title
        : '${group.title} (${group.colors})';

    return WsDialogCallout(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            title,
            style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
          ),
          Text(
            '${group.devices.length} registros com passagens em datas '
            'diferentes, sem sobreposição na oficina.',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
          Text(
            codesText,
            style: WsTextStyles.monoSm.copyWith(
              color: WsColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Semantics(
                identifier: 'customerDetail.unifyButton.$firstCode',
                button: true,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop((group, DuplicateNoticeAction.unify)),
                  icon: const Icon(Symbols.call_merge, size: 18),
                  label: const Text('Unificar'),
                ),
              ),
              Semantics(
                identifier: 'customerDetail.dismissDuplicatesButton.$firstCode',
                button: true,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop((group, DuplicateNoticeAction.dismiss)),
                  icon: const Icon(Symbols.close, size: 18),
                  label: const Text('Pular por agora'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
