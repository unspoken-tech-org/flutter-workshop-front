import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';

class UnifyDevicesModal extends StatefulWidget {
  final ProtoDuplicateGroup group;

  const UnifyDevicesModal({super.key, required this.group});

  static Future<String?> show(
    BuildContext context, {
    required ProtoDuplicateGroup group,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => UnifyDevicesModal(group: group),
    );
  }

  @override
  State<UnifyDevicesModal> createState() => _UnifyDevicesModalState();
}

class _UnifyDevicesModalState extends State<UnifyDevicesModal> {
  late String _selectedTargetCode;

  @override
  void initState() {
    super.initState();
    _selectedTargetCode = widget.group.devices.first.code;
  }

  @override
  Widget build(BuildContext context) {
    final absorbedDevices = widget.group.devices
        .where((d) => d.code != _selectedTargetCode)
        .toList();
    final totalOrders = widget.group.devices.fold<int>(
      0,
      (sum, d) => sum + d.orders.length,
    );

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.call_merge, color: Colors.amber.shade800),
          const SizedBox(width: 8),
          const Expanded(child: Text('Unificar aparelhos físicos')),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.group.title} (${widget.group.colors})',
                style: WsTextStyles.h4,
              ),
              const SizedBox(height: 6),
              Text(
                'Escolha qual registro permanecerá como aparelho de destino. '
                'Os demais serão absorvidos.',
                style: WsTextStyles.body2.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              const Text(
                'Aparelho de destino (principal):',
                style: WsTextStyles.h5,
              ),
              const SizedBox(height: 8),
              ...widget.group.devices.map(
                (device) => _TargetDeviceOptionTile(
                  device: device,
                  isSelected: device.code == _selectedTargetCode,
                  onTap: () {
                    setState(() {
                      _selectedTargetCode = device.code;
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 18,
                          color: Colors.green.shade800,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Todas as $totalOrders OS, problemas relatados e '
                            'orçamentos serão preservados em $_selectedTargetCode.',
                            style: WsTextStyles.h6.copyWith(
                              color: Colors.green.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (absorbedDevices.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Absorvido(s): ${absorbedDevices.map((d) => d.code).join(', ')}',
                        style: WsTextStyles.caption.copyWith(
                          color: Colors.green.shade900,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        Semantics(
          identifier: 'proto.customerDevices.unifyCancel',
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
        ),
        Semantics(
          identifier: 'proto.customerDevices.unifyConfirm',
          child: ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(_selectedTargetCode),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade800,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Confirmar unificação'),
          ),
        ),
      ],
    );
  }
}

class _TargetDeviceOptionTile extends StatelessWidget {
  final ProtoPhysicalDevice device;
  final bool isSelected;
  final VoidCallback onTap;

  const _TargetDeviceOptionTile({
    required this.device,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'proto.customerDevices.unifyTarget.${device.code}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.amber.shade50 : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? Colors.amber.shade700 : Colors.grey.shade300,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: isSelected ? Colors.amber.shade800 : Colors.black45,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Text(device.code, style: WsTextStyles.h5),
                        if (device.label != null)
                          Text(
                            '• ${device.label}',
                            style: WsTextStyles.body2.copyWith(
                              color: Colors.black87,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${device.orders.length} OS'
                      '${device.serialNumber != null ? ' • S/N: ${device.serialNumber}' : ' • Sem S/N'}',
                      style: WsTextStyles.caption.copyWith(
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                isSelected ? 'Destino' : 'Será absorvido',
                style: WsTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.amber.shade900 : Colors.black45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
