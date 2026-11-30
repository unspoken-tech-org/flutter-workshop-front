import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';

class DuplicateWarningBanner extends StatelessWidget {
  final ProtoDuplicateGroup group;
  final VoidCallback onUnify;
  final VoidCallback onDismiss;

  const DuplicateWarningBanner({
    super.key,
    required this.group,
    required this.onUnify,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final codesText = group.devices
        .map((d) => '${d.code} (${d.orders.length} OS)')
        .join('  •  ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade400, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.merge_type,
                  color: Colors.amber.shade900,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Possíveis duplicados — unificar?',
                      style: WsTextStyles.h4.copyWith(
                        color: Colors.amber.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Encontramos ${group.devices.length} registros de '
                      '${group.title} (${group.colors}) com passagens em '
                      'datas diferentes, sem sobreposição na oficina.',
                      style: WsTextStyles.body2.copyWith(color: Colors.black87),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      codesText,
                      style: WsTextStyles.h6.copyWith(
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              Semantics(
                identifier:
                    'proto.customerDevices.unifyButton.${group.devices.first.code}',
                child: ElevatedButton.icon(
                  onPressed: onUnify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade800,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.call_merge, size: 18),
                  label: const Text('Unificar'),
                ),
              ),
              Semantics(
                identifier:
                    'proto.customerDevices.dismissDuplicatesButton.${group.devices.first.code}',
                child: OutlinedButton.icon(
                  onPressed: onDismiss,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.amber.shade900,
                    side: BorderSide(color: Colors.amber.shade700),
                  ),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Dispensar aviso'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
