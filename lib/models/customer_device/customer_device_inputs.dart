import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';

class CreateCustomerDeviceInput {
  const CreateCustomerDeviceInput({
    required this.customerId,
    required this.typeBrandModel,
    required this.colors,
    this.serialNumber,
    this.label,
    this.physicalNotes,
  });

  final int customerId;
  final TypeBrandModelInput typeBrandModel;
  final List<String> colors;
  final String? serialNumber;
  final String? label;
  final String? physicalNotes;

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'typeBrandModel': typeBrandModel.toJson(),
      'colors': colors,
      if (serialNumber != null && serialNumber!.trim().isNotEmpty)
        'serialNumber': serialNumber!.trim(),
      if (label != null && label!.trim().isNotEmpty) 'label': label!.trim(),
      if (physicalNotes != null && physicalNotes!.trim().isNotEmpty)
        'physicalNotes': physicalNotes!.trim(),
    };
  }
}

/// Write-only input for `PATCH /v1/customer-devices/{id}` (F11).
///
/// Only editable fixed attributes of the physical device are serialized.
class UpdateCustomerDeviceInput {
  const UpdateCustomerDeviceInput({
    this.typeBrandModel,
    this.colors,
    this.serialNumber,
    this.label,
    this.physicalNotes,
    this.voltage,
    this.clearVoltage = false,
    this.labelScanId,
  }) : assert(
         !(voltage != null && clearVoltage),
         'Use voltage or clearVoltage, not both',
       );

  final TypeBrandModelInput? typeBrandModel;
  final List<String>? colors;
  final String? serialNumber;
  final String? label;
  final String? physicalNotes;

  /// Define a tensão do aparelho (semântica PATCH: enviar o enum define).
  final DeviceVoltage? voltage;

  /// Envia `""` para limpar a tensão para `null` no backend.
  final bool clearVoltage;

  /// Leitura `MODEL_WITHOUT_SERIAL` consumida por este PATCH.
  final String? labelScanId;

  Map<String, dynamic> toJson() {
    return {
      if (typeBrandModel != null) 'typeBrandModel': typeBrandModel!.toJson(),
      if (colors != null) 'colors': colors,
      if (serialNumber != null) 'serialNumber': serialNumber,
      if (label != null) 'label': label,
      if (physicalNotes != null) 'physicalNotes': physicalNotes,
      if (voltage != null) 'voltage': voltage!.apiValue,
      if (clearVoltage) 'voltage': '',
      if (labelScanId != null) 'labelScanId': labelScanId,
    };
  }
}

class MergeCustomerDevicesInput {
  const MergeCustomerDevicesInput({required this.sourceIds});

  final List<int> sourceIds;

  Map<String, dynamic> toJson() => {'sourceIds': sourceIds};
}
