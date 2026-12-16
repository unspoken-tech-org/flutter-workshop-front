import 'package:collection/collection.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';

class ServiceOrderQuery {
  const ServiceOrderQuery({
    this.q,
    this.status = const [],
    this.technicianId,
    this.urgency,
    this.revision,
    this.deviceTypes = const [],
    this.deviceBrands = const [],
    this.initialEntryDate,
    this.finalEntryDate,
    this.initialDepartureDate,
    this.finalDepartureDate,
    this.alert,
    this.page = 0,
    this.size = 15,
    this.sort,
  });

  final String? q;
  final List<StatusEnum> status;
  final int? technicianId;
  final bool? urgency;
  final bool? revision;
  final List<int> deviceTypes;
  final List<int> deviceBrands;
  final DateTime? initialEntryDate;
  final DateTime? finalEntryDate;
  final DateTime? initialDepartureDate;
  final DateTime? finalDepartureDate;

  /// Filtro operacional opcional (`alert=READY_AWAITING_PICKUP`,
  /// `alert=WITHOUT_CONTACT` ou `alert=NEEDS_ATTENTION`).
  final ServiceOrderAlert? alert;

  final int page;
  final int size;
  final String? sort;

  bool get hasSearchTerm => q != null && q!.trim().isNotEmpty;

  Map<String, dynamic> toQueryParameters() {
    final params = <String, dynamic>{'page': page, 'size': size};
    if (hasSearchTerm) {
      params['q'] = q!.trim();
    }
    if (status.isNotEmpty) {
      params['status'] = status.map((s) => s.dbName).toList();
    }
    if (technicianId != null) {
      params['technicianId'] = technicianId;
    }
    if (urgency != null) {
      params['urgency'] = urgency;
    }
    if (revision != null) {
      params['revision'] = revision;
    }
    if (deviceTypes.isNotEmpty) {
      params['deviceTypes'] = deviceTypes;
    }
    if (deviceBrands.isNotEmpty) {
      params['deviceBrands'] = deviceBrands;
    }
    if (initialEntryDate != null) {
      params['initialEntryDate'] = _formatDate(initialEntryDate!);
    }
    if (finalEntryDate != null) {
      params['finalEntryDate'] = _formatDate(finalEntryDate!);
    }
    if (initialDepartureDate != null) {
      params['initialDepartureDate'] = _formatDate(initialDepartureDate!);
    }
    if (finalDepartureDate != null) {
      params['finalDepartureDate'] = _formatDate(finalDepartureDate!);
    }
    if (alert != null) {
      params['alert'] = alert!.apiValue;
    }
    if (sort != null && sort!.isNotEmpty) {
      params['sort'] = sort;
    }
    return params;
  }

  static String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  ServiceOrderQuery copyWith({
    String? q,
    bool clearQ = false,
    List<StatusEnum>? status,
    int? technicianId,
    bool clearTechnicianId = false,
    bool? urgency,
    bool clearUrgency = false,
    bool? revision,
    bool clearRevision = false,
    List<int>? deviceTypes,
    List<int>? deviceBrands,
    DateTime? initialEntryDate,
    bool clearInitialEntryDate = false,
    DateTime? finalEntryDate,
    bool clearFinalEntryDate = false,
    DateTime? initialDepartureDate,
    bool clearInitialDepartureDate = false,
    DateTime? finalDepartureDate,
    bool clearFinalDepartureDate = false,
    ServiceOrderAlert? alert,
    bool clearAlert = false,
    int? page,
    int? size,
    String? sort,
    bool clearSort = false,
  }) {
    return ServiceOrderQuery(
      q: clearQ ? null : (q ?? this.q),
      status: status ?? this.status,
      technicianId: clearTechnicianId
          ? null
          : (technicianId ?? this.technicianId),
      urgency: clearUrgency ? null : (urgency ?? this.urgency),
      revision: clearRevision ? null : (revision ?? this.revision),
      deviceTypes: deviceTypes ?? this.deviceTypes,
      deviceBrands: deviceBrands ?? this.deviceBrands,
      initialEntryDate: clearInitialEntryDate
          ? null
          : (initialEntryDate ?? this.initialEntryDate),
      finalEntryDate: clearFinalEntryDate
          ? null
          : (finalEntryDate ?? this.finalEntryDate),
      initialDepartureDate: clearInitialDepartureDate
          ? null
          : (initialDepartureDate ?? this.initialDepartureDate),
      finalDepartureDate: clearFinalDepartureDate
          ? null
          : (finalDepartureDate ?? this.finalDepartureDate),
      alert: clearAlert ? null : (alert ?? this.alert),
      page: page ?? this.page,
      size: size ?? this.size,
      sort: clearSort ? null : (sort ?? this.sort),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ServiceOrderQuery &&
        other.q == q &&
        const ListEquality<StatusEnum>().equals(other.status, status) &&
        other.technicianId == technicianId &&
        other.urgency == urgency &&
        other.revision == revision &&
        const ListEquality<int>().equals(other.deviceTypes, deviceTypes) &&
        const ListEquality<int>().equals(other.deviceBrands, deviceBrands) &&
        other.initialEntryDate == initialEntryDate &&
        other.finalEntryDate == finalEntryDate &&
        other.initialDepartureDate == initialDepartureDate &&
        other.finalDepartureDate == finalDepartureDate &&
        other.alert == alert &&
        other.page == page &&
        other.size == size &&
        other.sort == sort;
  }

  @override
  int get hashCode => Object.hash(
    q,
    const ListEquality<StatusEnum>().hash(status),
    technicianId,
    urgency,
    revision,
    const ListEquality<int>().hash(deviceTypes),
    const ListEquality<int>().hash(deviceBrands),
    initialEntryDate,
    finalEntryDate,
    initialDepartureDate,
    finalDepartureDate,
    alert,
    page,
    size,
    sort,
  );
}
