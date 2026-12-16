import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/duplicate_notice_chip.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:material_symbols_icons/symbols.dart';

class UnifyDevicesModal extends StatefulWidget {
  final CustomerDuplicateGroup group;

  const UnifyDevicesModal({super.key, required this.group});

  static Future<int?> show(
    BuildContext context, {
    required CustomerDuplicateGroup group,
  }) {
    return showDialog<int>(
      context: context,
      builder: (context) => UnifyDevicesModal(group: group),
    );
  }

  @override
  State<UnifyDevicesModal> createState() => _UnifyDevicesModalState();
}

class _UnifyDevicesModalState extends State<UnifyDevicesModal> {
  late int _selectedTargetId;

  @override
  void initState() {
    super.initState();
    _selectedTargetId = widget.group.devices.first.id;
  }

  static bool _isBlankLabel(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty || trimmed.toLowerCase() == 'sem etiqueta';
  }

  static bool _isBlank(String? value) => (value?.trim() ?? '').isEmpty;

  List<String> _copiedFieldsPreview(
    CustomerDeviceSummary target,
    List<CustomerDeviceSummary> absorbed,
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
      (d) => d.id == _selectedTargetId,
    );
    final absorbedDevices = widget.group.devices
        .where((d) => d.id != _selectedTargetId)
        .toList();
    final totalOrders = widget.group.devices.fold<int>(
      0,
      (sum, d) => sum + d.orderCount,
    );
    final copiedFields = _copiedFieldsPreview(targetDevice, absorbedDevices);
    final subtitle = widget.group.colors.isEmpty
        ? widget.group.title
        : '${widget.group.title} (${widget.group.colors})';

    return WsDialog(
      title: 'Unificar aparelhos físicos',
      subtitle: subtitle,
      icon: Symbols.call_merge,
      semanticsPrefix: 'customerDetail.unify',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Escolha qual registro permanecerá como aparelho de destino. '
            'Os demais serão absorvidos.',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
          const SizedBox(height: WsSpacing.lg),
          Text(
            'Aparelho de destino (principal):',
            style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
          ),
          const SizedBox(height: WsSpacing.sm),
          ...widget.group.devices.map(
            (device) => UnifyTargetDeviceOptionTile(
              device: device,
              isSelected: device.id == _selectedTargetId,
              onTap: () {
                setState(() {
                  _selectedTargetId = device.id;
                });
              },
            ),
          ),
          const SizedBox(height: WsSpacing.lg),
          WsDialogCallout(
            tone: WsDialogTone.success,
            icon: Symbols.verified_user,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: WsSpacing.sm,
              children: [
                Text(
                  'Todas as $totalOrders OS, problemas relatados e '
                  'orçamentos serão preservados em ${targetDevice.code}.',
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.successText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (absorbedDevices.isNotEmpty)
                  Text(
                    'Absorvido(s): ${absorbedDevices.map((d) => d.code).join(', ')}',
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.successText,
                    ),
                  ),
                Text(
                  'Campos vazios no destino (etiqueta, S/N e observações) '
                  'são copiados automaticamente do(s) aparelho(s) absorvido(s).',
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.successText,
                  ),
                ),
                if (copiedFields.isNotEmpty)
                  Text(
                    'Será copiado para ${targetDevice.code}: ${copiedFields.join(', ')}.',
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.successText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'customerDetail.unifyCancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: 'Confirmar unificação',
        icon: Symbols.check,
        semanticsIdentifier: 'customerDetail.unifyConfirm',
        onPressed: () => Navigator.of(context).pop(_selectedTargetId),
      ),
    );
  }
}

class UnifyTargetDeviceOptionTile extends StatelessWidget {
  final CustomerDeviceSummary device;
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
    final hasLabel = device.label != null && device.label!.trim().isNotEmpty;
    final hasSerial =
        device.serialNumber != null && device.serialNumber!.trim().isNotEmpty;

    return Semantics(
      identifier: 'customerDetail.unifyTarget.${device.code}',
      button: true,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        child: Container(
          margin: const EdgeInsets.only(bottom: WsSpacing.sm),
          padding: const EdgeInsets.all(WsSpacing.md),
          decoration: BoxDecoration(
            color: isSelected ? WsColors.primaryTint : WsColors.surface,
            borderRadius: BorderRadius.circular(WsRadius.sm),
            border: Border.all(
              color: isSelected ? WsColors.primary : WsColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.md,
            children: [
              Icon(
                isSelected
                    ? Symbols.radio_button_checked
                    : Symbols.radio_button_unchecked,
                size: 20,
                color: isSelected ? WsColors.primary : WsColors.textMuted,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Wrap(
                      spacing: WsSpacing.sm,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          device.code,
                          style: WsTextStyles.monoMd.copyWith(
                            color: WsColors.textPrimary,
                          ),
                        ),
                        if (hasLabel)
                          Text(
                            '• ${device.label}',
                            overflow: TextOverflow.ellipsis,
                            style: WsTextStyles.bodySm.copyWith(
                              color: WsColors.textPrimary,
                            ),
                          ),
                      ],
                    ),
                    Text(
                      '${device.orderCount} OS'
                      '${hasSerial ? ' • S/N: ${device.serialNumber}' : ' • Sem S/N'}',
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: WsSpacing.sm),
              Text(
                isSelected ? 'Destino' : 'Será absorvido',
                style: WsTextStyles.labelMd.copyWith(
                  color: isSelected ? WsColors.primary : WsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
