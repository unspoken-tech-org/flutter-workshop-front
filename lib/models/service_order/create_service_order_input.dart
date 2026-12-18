import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';

class NewDeviceForOrderInput {
  const NewDeviceForOrderInput({
    required this.customerId,
    required this.typeBrandModel,
    required this.colors,
    this.serialNumber,
    this.label,
    this.physicalNotes,
    this.voltage,
  });

  final int customerId;
  final TypeBrandModelInput typeBrandModel;
  final List<String> colors;
  final String? serialNumber;
  final String? label;
  final String? physicalNotes;
  final DeviceVoltage? voltage;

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
      if (voltage != null) 'voltage': voltage!.apiValue,
    };
  }
}

class CreateServiceOrderInput {
  const CreateServiceOrderInput({
    this.customerDeviceId,
    this.newDevice,
    this.technicianId,
    required this.problem,
    this.observation,
    this.budgetFee,
    this.urgency = false,
    this.revision = false,
    this.originOrderId,
    this.warrantyDays,
    this.accessories = const [],
    this.notifyCustomer,
    this.notifyPhoneId,
    this.labelScanId,
  }) : assert(
         (customerDeviceId != null) != (newDevice != null),
         'Exactly one of customerDeviceId or newDevice must be provided',
       );

  final int? customerDeviceId;
  final NewDeviceForOrderInput? newDevice;
  final int? technicianId;
  final String problem;
  final String? observation;
  final Money? budgetFee;
  final bool urgency;
  final bool revision;
  final int? originOrderId;
  final int? warrantyDays;
  final List<String> accessories;

  /// Confirmação automática por WhatsApp (`SERVICE_ORDER_CREATED`). `null`
  /// omite o campo (template desabilitado), mantendo o contrato anterior.
  final bool? notifyCustomer;

  /// Telefone que recebe a confirmação; `null` usa o principal.
  final int? notifyPhoneId;

  /// Leitura de etiqueta consumida junto com a OS (raiz do payload).
  final String? labelScanId;

  Map<String, dynamic> toJson() {
    return {
      if (customerDeviceId != null) 'customerDeviceId': customerDeviceId,
      if (newDevice != null) 'newDevice': newDevice!.toJson(),
      if (technicianId != null) 'technicianId': technicianId,
      'problem': problem.trim(),
      if (observation != null && observation!.trim().isNotEmpty)
        'observation': observation!.trim(),
      if (budgetFee != null) 'budgetFee': budgetFee!.toJson(),
      'urgency': urgency,
      'revision': revision,
      if (originOrderId != null) 'originOrderId': originOrderId,
      if (warrantyDays != null) 'warrantyDays': warrantyDays,
      if (accessories.isNotEmpty) 'accessories': accessories,
      if (notifyCustomer != null) 'notifyCustomer': notifyCustomer,
      if (notifyCustomer == true && notifyPhoneId != null)
        'notifyPhoneId': notifyPhoneId,
      if (labelScanId != null) 'labelScanId': labelScanId,
    };
  }
}
