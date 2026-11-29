import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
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

  static bool _isBlankLabel(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty || trimmed.toLowerCase() == 'sem etiqueta';
  }

  static bool _isBlank(String? value) => (value?.trim() ?? '').isEmpty;

  List<String> _copiedFieldsPreview(
    ProtoPhysicalDevice target,
    List<ProtoPhysicalDevice> absorbed,
  ) {
    final copied = <String>[];

    if (_isBlankLabel(target.label)) {
      for (final d in absorbed) {
        if (!_isBlankLabel(d.label)) {
          copied.add('Etiqueta ("${d.label!.trim()}")');
          break;
        }
      }
    }
    if (_isBlank(target.serialNumber)) {
      for (final d in absorbed) {
        if (!_isBlank(d.serialNumber)) {
          copied.add('S/N ("${d.serialNumber!.trim()}")');
          break;
        }
      }
    }
    if (_isBlank(target.physicalNotes)) {
      for (final d in absorbed) {
        if (!_isBlank(d.physicalNotes)) {
          copied.add('Observações físicas');
          break;
        }
      }
    }

    return copied;
  }

  @override
  Widget build(BuildContext context) {
    final targetDevice = widget.group.devices.firstWhere(
      (d) => d.code == _selectedTargetCode,
    );
    final absorbedDevices = widget.group.devices
        .where((d) => d.code != _selectedTargetCode)
        .toList();
    final totalOrders = widget.group.devices.fold<int>(
      0,
      (sum, d) => sum + d.orders.length,
    );
    final copiedFields = _copiedFieldsPreview(targetDevice, absorbedDevices);

    return WsDialog(
      title: 'Unificar aparelhos físicos',
      subtitle: '${widget.group.title} (${widget.group.colors})',
      icon: Icons.call_merge,
      semanticsPrefix: 'proto.customerDevices.unify',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
            (device) => UnifyTargetDeviceOptionTile(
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
                const SizedBox(height: 8),
                Text(
                  'Campos vazios no destino (etiqueta, S/N e observações) '
                  'são copiados automaticamente do(s) aparelho(s) absorvido(s).',
                  style: WsTextStyles.caption.copyWith(
                    color: Colors.green.shade900,
                  ),
                ),
                if (copiedFields.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Será copiado para $_selectedTargetCode: ${copiedFields.join(', ')}.',
                    style: WsTextStyles.caption.copyWith(
                      color: Colors.green.shade900,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'proto.customerDevices.unifyCancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: 'Confirmar unificação',
        icon: Icons.check,
        semanticsIdentifier: 'proto.customerDevices.unifyConfirm',
        onPressed: () => Navigator.of(context).pop(_selectedTargetCode),
      ),
    );
  }
}

class UnifyTargetDeviceOptionTile extends StatelessWidget {
  final ProtoPhysicalDevice device;
  final bool isSelected;
  final VoidCallback onTap;

  const UnifyTargetDeviceOptionTile({
    super.key,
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
            color: isSelected ? WsColors.primaryTint : WsColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? WsColors.primary : WsColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: isSelected ? WsColors.primary : Colors.black45,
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
                          Flexible(
                            child: Text(
                              '• ${device.label}',
                              overflow: TextOverflow.ellipsis,
                              style: WsTextStyles.body2.copyWith(
                                color: Colors.black87,
                              ),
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
                  color: isSelected ? WsColors.primaryDark : Colors.black45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
