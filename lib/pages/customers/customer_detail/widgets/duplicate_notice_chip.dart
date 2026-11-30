import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';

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
    return Semantics(
      identifier: 'customerDetail.duplicatesChip',
      button: true,
      child: Material(
        color: Colors.amber.shade50,
        shape: StadiumBorder(side: BorderSide(color: Colors.amber.shade300)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => unawaited(_open(context)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(Icons.merge_type, size: 16, color: Colors.amber.shade900),
                Text(
                  label,
                  style: WsTextStyles.body2.copyWith(
                    color: Colors.amber.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '· Revisar',
                  style: WsTextStyles.body2.copyWith(
                    color: Colors.amber.shade900,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.amber.shade900,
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

class _DuplicatesDialog extends StatelessWidget {
  final List<CustomerDuplicateGroup> groups;
  final VoidCallback? onOpenAllDuplicates;

  const _DuplicatesDialog({required this.groups, this.onOpenAllDuplicates});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Possíveis duplicados'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                'Avisos pulados valem apenas nesta sessão e voltam a aparecer ao recarregar a página.',
                style: WsTextStyles.caption.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
              for (final g in groups) _DuplicateGroupTile(group: g),
            ],
          ),
        ),
      ),
      actions: [
        if (onOpenAllDuplicates != null)
          Semantics(
            identifier: 'customerDetail.duplicatesDialog.openAll',
            button: true,
            child: TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                onOpenAllDuplicates!();
              },
              child: const Text('Ver todos os duplicados'),
            ),
          ),
        Semantics(
          identifier: 'customerDetail.duplicatesDialog.close',
          button: true,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fechar'),
          ),
        ),
      ],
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

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(title, style: WsTextStyles.h5),
          Text(
            '${group.devices.length} registros com passagens em datas '
            'diferentes, sem sobreposição na oficina.',
            style: WsTextStyles.body2.copyWith(color: WsColors.textSecondary),
          ),
          Text(
            codesText,
            style: WsTextStyles.h6.copyWith(color: WsColors.textPrimary),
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
                  icon: const Icon(Icons.call_merge, size: 18),
                  label: const Text('Unificar'),
                ),
              ),
              Semantics(
                identifier: 'customerDetail.dismissDuplicatesButton.$firstCode',
                button: true,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop((group, DuplicateNoticeAction.dismiss)),
                  icon: const Icon(Icons.close, size: 18),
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
