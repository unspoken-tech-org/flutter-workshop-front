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

  /// Filtro operacional opcional (`alert=READY_AWAITING_PICKUP` ou
  /// `alert=WITHOUT_CONTACT`).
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
      alert: clearAlert ? null : (alert ?? this.alert),
      page: page ?? this.page,
      size: size ?? this.size,
      sort: clearSort ? null : (sort ?? this.sort),
    );
  }
}
