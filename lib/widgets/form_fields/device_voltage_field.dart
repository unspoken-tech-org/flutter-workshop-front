import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';

/// Campo de Tensão compartilhado entre o cadastro de novo aparelho e a edição
/// do aparelho físico da OS.
///
/// A opção "Não informado" representa `null`; os demais itens usam o valor
/// literal do enum da API (`V127`, `V220`, `BIVOLT`, `BATTERY_DC`).
class DeviceVoltageField extends StatelessWidget {
  final DeviceVoltage? value;
  final ValueChanged<DeviceVoltage?> onChanged;
  final String? semanticsIdentifier;
  final bool enabled;

  const DeviceVoltageField({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticsIdentifier,
    this.enabled = true,
  });

  static const _items = [
    WsDropdownOption<String>(
      value: '',
      label: DeviceVoltage.notInformedLabel,
      semanticsKey: 'notInformed',
    ),
    WsDropdownOption<String>(
      value: 'V127',
      label: '127V',
      semanticsKey: 'v127',
    ),
    WsDropdownOption<String>(
      value: 'V220',
      label: '220V',
      semanticsKey: 'v220',
    ),
    WsDropdownOption<String>(
      value: 'BIVOLT',
      label: 'Bivolt',
      semanticsKey: 'bivolt',
    ),
    WsDropdownOption<String>(
      value: 'BATTERY_DC',
      label: 'Bateria/DC',
      semanticsKey: 'batteryDc',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return WsDropdownFormField<String>(
      semanticsIdentifier: semanticsIdentifier,
      headerLabel: 'Tensão',
      value: value?.apiValue ?? '',
      items: _items,
      enabled: enabled,
      onChanged: (selected) => onChanged(DeviceVoltage.fromApiValue(selected)),
    );
  }
}
