import 'package:flutter_workshop_front/core/money/money.dart';

/// Write-only input for `PATCH /v1/service-orders/{id}` (F11).
///
/// Only editable fields are serialized; omitted (`null`) fields keep their
/// persisted value on the server.
class UpdateServiceOrderInput {
  const UpdateServiceOrderInput({
    this.problem,
    this.observation,
    this.budget,
    this.budgetFee,
    this.serviceValue,
    this.technicianId,
    this.entryDate,
    this.warrantyDays,
    this.accessories,
  });

  final String? problem;
  final String? observation;
  final String? budget;
  final Money? budgetFee;
  final Money? serviceValue;
  final int? technicianId;
  final DateTime? entryDate;
  final int? warrantyDays;
  final List<String>? accessories;

  Map<String, dynamic> toJson() {
    return {
      if (problem != null) 'problem': problem,
      if (observation != null) 'observation': observation,
      if (budget != null) 'budget': budget,
      if (budgetFee != null) 'budgetFee': budgetFee!.toJson(),
      if (serviceValue != null) 'serviceValue': serviceValue!.toJson(),
      if (technicianId != null) 'technicianId': technicianId,
      if (entryDate != null) 'entryDate': entryDate!.toIso8601String(),
      if (warrantyDays != null) 'warrantyDays': warrantyDays,
      if (accessories != null) 'accessories': accessories,
    };
  }
}
