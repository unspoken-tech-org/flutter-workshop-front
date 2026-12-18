/// Tensão elétrica do aparelho persistida em `customer_devices.voltage`.
///
/// O enum da API é fechado; a exibição para o usuário usa [label] e `null`
/// aparece como "Não informado".
enum DeviceVoltage {
  v127('V127', '127V'),
  v220('V220', '220V'),
  bivolt('BIVOLT', 'Bivolt'),
  batteryDc('BATTERY_DC', 'Bateria/DC');

  const DeviceVoltage(this.apiValue, this.label);

  /// Valor aceito/enviado pela API (`V127`, `V220`, `BIVOLT`, `BATTERY_DC`).
  final String apiValue;

  /// Rótulo exibido na UI.
  final String label;

  static const String notInformedLabel = 'Não informado';

  /// Converte o valor da API; vazio, `null` ou desconhecido vira `null`.
  static DeviceVoltage? fromApiValue(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final voltage in values) {
      if (voltage.apiValue == value) return voltage;
    }
    return null;
  }

  /// Texto de exibição para um valor possivelmente nulo.
  static String displayLabel(DeviceVoltage? value) =>
      value?.label ?? notInformedLabel;
}
