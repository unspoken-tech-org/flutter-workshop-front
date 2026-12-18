import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';

/// Confiança abaixo da qual o campo lido é destacado para revisão.
const double labelScanLowConfidence = 0.8;

/// Motivo de qualidade devolvido por `POST /v1/label-scans` (`qualityIssue`).
enum LabelScanQualityIssue {
  blurry('BLURRY', 'A foto saiu tremida'),
  glare('GLARE', 'Tem reflexo na etiqueta'),
  tooDark('TOO_DARK', 'Está escuro demais'),
  cutOff('CUT_OFF', 'A etiqueta ficou cortada'),
  other('OTHER', 'A foto não ficou boa para leitura');

  const LabelScanQualityIssue(this.apiValue, this.message);

  final String apiValue;

  /// Mensagem do motivo para o usuário.
  final String message;

  /// `null` para ausente; valor desconhecido vira [other].
  static LabelScanQualityIssue? fromApiValue(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final issue in values) {
      if (issue.apiValue == value) return issue;
    }
    return other;
  }
}

/// Um campo lido da etiqueta (`{value, confidence}`).
class LabelScanField {
  const LabelScanField({this.value, this.confidence = 0});

  final String? value;
  final double confidence;

  /// Valor não vazio (aparado), ou `null`.
  String? get text {
    final v = value?.trim();
    return v == null || v.isEmpty ? null : v;
  }

  /// Lido, mas com confiança abaixo de [labelScanLowConfidence].
  bool get isLowConfidence =>
      text != null && confidence < labelScanLowConfidence;

  factory LabelScanField.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return const LabelScanField();
    return LabelScanField(
      value: json['value'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
    );
  }
}

class LabelScanExtracted {
  const LabelScanExtracted({
    this.brand = const LabelScanField(),
    this.model = const LabelScanField(),
    this.labelType = const LabelScanField(),
    this.serialNumber = const LabelScanField(),
    this.voltage = const LabelScanField(),
  });

  final LabelScanField brand;
  final LabelScanField model;
  final LabelScanField labelType;
  final LabelScanField serialNumber;
  final LabelScanField voltage;

  /// Nenhum campo lido.
  bool get isEmpty => [
    brand,
    model,
    labelType,
    serialNumber,
    voltage,
  ].every((f) => f.text == null);

  factory LabelScanExtracted.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return const LabelScanExtracted();
    return LabelScanExtracted(
      brand: LabelScanField.fromJson(json['brand']),
      model: LabelScanField.fromJson(json['model']),
      labelType: LabelScanField.fromJson(json['labelType']),
      serialNumber: LabelScanField.fromJson(json['serialNumber']),
      voltage: LabelScanField.fromJson(json['voltage']),
    );
  }
}

/// Item do catálogo casado exatamente (`value` canônico + id), ou sem match.
class LabelScanCatalogMatch {
  const LabelScanCatalogMatch({this.value, this.id});

  final String? value;
  final int? id;

  bool get matched => id != null && (value?.isNotEmpty ?? false);

  factory LabelScanCatalogMatch.fromJson(Object? json, String idKey) {
    if (json is! Map<String, dynamic>) return const LabelScanCatalogMatch();
    return LabelScanCatalogMatch(
      value: json['value'] as String?,
      id: (json[idKey] as num?)?.toInt(),
    );
  }
}

class LabelScanSuggestion {
  const LabelScanSuggestion({
    this.type = const LabelScanCatalogMatch(),
    this.brand = const LabelScanCatalogMatch(),
    this.model = const LabelScanCatalogMatch(),
    this.serialNumber,
    this.voltage,
  });

  final LabelScanCatalogMatch type;
  final LabelScanCatalogMatch brand;
  final LabelScanCatalogMatch model;
  final String? serialNumber;
  final DeviceVoltage? voltage;

  factory LabelScanSuggestion.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return const LabelScanSuggestion();
    return LabelScanSuggestion(
      type: LabelScanCatalogMatch.fromJson(json['type'], 'typeId'),
      brand: LabelScanCatalogMatch.fromJson(json['brand'], 'brandId'),
      model: LabelScanCatalogMatch.fromJson(json['model'], 'modelId'),
      serialNumber: json['serialNumber'] as String?,
      voltage: DeviceVoltage.fromApiValue(json['voltage'] as String?),
    );
  }
}

enum ExistingDeviceMatchType {
  serial('SERIAL'),
  modelWithoutSerial('MODEL_WITHOUT_SERIAL'),
  none('NONE');

  const ExistingDeviceMatchType(this.apiValue);

  final String apiValue;

  static ExistingDeviceMatchType fromApiValue(String? value) {
    for (final match in values) {
      if (match.apiValue == value) return match;
    }
    return none;
  }
}

/// Aparelho do cliente encontrado pela leitura (`existingDevice.candidates`).
class LabelScanCandidate {
  const LabelScanCandidate({
    required this.id,
    required this.code,
    this.typeId,
    this.typeName = '',
    this.brandId,
    this.brandName = '',
    this.modelId,
    this.modelName = '',
    this.colors = const [],
    this.label,
    this.serialNumber,
    this.voltage,
    this.disposed = false,
    this.hasOpenOrder = false,
    this.openOrderId,
  });

  final int id;
  final String code;
  final int? typeId;
  final String typeName;
  final int? brandId;
  final String brandName;
  final int? modelId;
  final String modelName;
  final List<String> colors;
  final String? label;
  final String? serialNumber;
  final DeviceVoltage? voltage;
  final bool disposed;
  final bool hasOpenOrder;
  final int? openOrderId;

  /// Descartado ou com OS aberta: não pode ser escolhido no diálogo do scan.
  bool get isBlocked => disposed || hasOpenOrder;

  factory LabelScanCandidate.fromJson(Map<String, dynamic> json) {
    final colors = json['colors'];
    return LabelScanCandidate(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String? ?? '',
      typeId: (json['typeId'] as num?)?.toInt(),
      typeName: json['typeName'] as String? ?? '',
      brandId: (json['brandId'] as num?)?.toInt(),
      brandName: json['brandName'] as String? ?? '',
      modelId: (json['modelId'] as num?)?.toInt(),
      modelName: json['modelName'] as String? ?? '',
      colors: colors is List
          ? [
              for (final c in colors)
                if (c is Map<String, dynamic> && c['name'] is String)
                  c['name'] as String,
            ]
          : const [],
      label: json['label'] as String?,
      serialNumber: json['serialNumber'] as String?,
      voltage: DeviceVoltage.fromApiValue(json['voltage'] as String?),
      disposed: json['disposed'] as bool? ?? false,
      hasOpenOrder: json['hasOpenOrder'] as bool? ?? false,
      openOrderId: (json['openOrderId'] as num?)?.toInt(),
    );
  }
}

class LabelScanExistingDevice {
  const LabelScanExistingDevice({
    this.match = ExistingDeviceMatchType.none,
    this.candidates = const [],
  });

  final ExistingDeviceMatchType match;
  final List<LabelScanCandidate> candidates;

  factory LabelScanExistingDevice.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return const LabelScanExistingDevice();
    final raw = json['candidates'];
    return LabelScanExistingDevice(
      match: ExistingDeviceMatchType.fromApiValue(json['match'] as String?),
      candidates: raw is List
          ? [
              for (final c in raw)
                if (c is Map<String, dynamic>) LabelScanCandidate.fromJson(c),
            ]
          : const [],
    );
  }
}

/// Resposta `201` de `POST /v1/label-scans` (contract §4.2).
class LabelScanResult {
  const LabelScanResult({
    required this.scanId,
    this.qualityIssue,
    this.sampleOptInAvailable = false,
    this.extracted = const LabelScanExtracted(),
    this.suggestion = const LabelScanSuggestion(),
    this.existingDevice = const LabelScanExistingDevice(),
    this.serialOnOtherCustomer = false,
  });

  final String scanId;
  final LabelScanQualityIssue? qualityIssue;
  final bool sampleOptInAvailable;
  final LabelScanExtracted extracted;
  final LabelScanSuggestion suggestion;
  final LabelScanExistingDevice existingDevice;
  final bool serialOnOtherCustomer;

  /// Leitura sem nada aproveitável: qualidade ruim ou extração vazia.
  bool get isUnusable => qualityIssue != null || extracted.isEmpty;

  factory LabelScanResult.fromJson(Map<String, dynamic> json) {
    return LabelScanResult(
      scanId: json['scanId'] as String,
      qualityIssue: LabelScanQualityIssue.fromApiValue(
        json['qualityIssue'] as String?,
      ),
      sampleOptInAvailable: json['sampleOptInAvailable'] as bool? ?? false,
      extracted: LabelScanExtracted.fromJson(json['extracted']),
      suggestion: LabelScanSuggestion.fromJson(json['suggestion']),
      existingDevice: LabelScanExistingDevice.fromJson(json['existingDevice']),
      serialOnOtherCustomer: json['serialOnOtherCustomer'] as bool? ?? false,
    );
  }
}

/// Resposta `200` de `PUT /v1/label-scans/{scanId}/sample`.
class LabelScanSampleSaved {
  const LabelScanSampleSaved({required this.scanId, this.savedAt});

  final String scanId;
  final DateTime? savedAt;

  factory LabelScanSampleSaved.fromJson(Map<String, dynamic> json) {
    return LabelScanSampleSaved(
      scanId: json['scanId'] as String,
      savedAt: DateTime.tryParse(json['savedAt'] as String? ?? ''),
    );
  }
}
