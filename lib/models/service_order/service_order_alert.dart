/// Filtro operacional opcional da listagem de OS (`GET /v1/service-orders`).
///
/// Os valores são os mesmos aceitos pela API em `alert=` e usam os limiares
/// devolvidos em `operationalAlerts.thresholds`.
enum ServiceOrderAlert {
  readyAwaitingPickup('READY_AWAITING_PICKUP', 'Prontos sem retirada'),
  withoutContact('WITHOUT_CONTACT', 'Sem contato'),
  needsAttention('NEEDS_ATTENTION', 'Precisam de atenção');

  const ServiceOrderAlert(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// Converte o valor recebido na rota (case-insensitive) ou devolve `null`.
  static ServiceOrderAlert? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toUpperCase();
    for (final alert in ServiceOrderAlert.values) {
      if (alert.apiValue == normalized) return alert;
    }
    return null;
  }
}
