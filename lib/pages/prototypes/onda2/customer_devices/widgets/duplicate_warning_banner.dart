import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';

enum DuplicateAction { unify, dismiss }

/// Aviso discreto de possíveis duplicados: um chip no cabeçalho da lista de
/// aparelhos. O detalhe e as ações (unificar / dispensar) ficam num diálogo.
class DuplicateNoticeChip extends StatelessWidget {
  final List<ProtoDuplicateGroup> groups;
  final ValueChanged<ProtoDuplicateGroup> onUnify;
  final ValueChanged<ProtoDuplicateGroup> onDismiss;

  const DuplicateNoticeChip({
    super.key,
    required this.groups,
    required this.onUnify,
    required this.onDismiss,
  });

  Future<void> _open(BuildContext context) async {
    final result = await showDialog<(ProtoDuplicateGroup, DuplicateAction)>(
      context: context,
      builder: (_) => _DuplicatesDialog(groups: groups),
    );
    if (result == null) return;
    final (group, action) = result;
    switch (action) {
      case DuplicateAction.unify:
        onUnify(group);
      case DuplicateAction.dismiss:
        onDismiss(group);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = groups.length;
    final label = n == 1 ? '1 possível duplicado' : '$n possíveis duplicados';
    return Semantics(
      identifier: 'proto.customerDevices.duplicatesNotice',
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
  final List<ProtoDuplicateGroup> groups;

  const _DuplicatesDialog({required this.groups});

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
        Semantics(
          identifier: 'proto.customerDevices.duplicatesDialog.close',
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
  final ProtoDuplicateGroup group;

  const _DuplicateGroupTile({required this.group});

  @override
  Widget build(BuildContext context) {
    final codesText = group.devices
        .map((d) => '${d.code} (${d.orders.length} OS)')
        .join('  •  ');
    final firstCode = group.devices.first.code;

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
          Text('${group.title} (${group.colors})', style: WsTextStyles.h5),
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
                identifier: 'proto.customerDevices.unifyButton.$firstCode',
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pop((group, DuplicateAction.unify)),
                  icon: const Icon(Icons.call_merge, size: 18),
                  label: const Text('Unificar'),
                ),
              ),
              Semantics(
                identifier:
                    'proto.customerDevices.dismissDuplicatesButton.$firstCode',
                child: TextButton.icon(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop((group, DuplicateAction.dismiss)),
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
