/// Variáveis aceitas nos templates de notificação.
///
/// O texto padrão de cada valor de exemplo espelha o que o usuário vê na
/// prévia da tela de Configurações → Mensagens.
enum NotificationPlaceholder {
  customer(key: 'cliente', label: 'Cliente', sample: 'Maria Silva'),
  order(key: 'os', label: 'OS', sample: '1042'),
  device(key: 'aparelho', label: 'Aparelho', sample: 'Micro-ondas Brastemp'),
  amount(key: 'valor', label: 'Valor', sample: r'R$ 180,00'),
  balance(key: 'saldo', label: 'Saldo', sample: r'R$ 130,00'),
  accessories(
    key: 'acessorios',
    label: 'Acessórios',
    sample: 'carregador, capa e película',
  ),
  defect(key: 'defeito', label: 'Defeito', sample: 'Não liga'),
  report(key: 'laudo', label: 'Laudo', sample: 'Troca da placa principal'),
  warranty(key: 'garantia', label: 'Garantia', sample: '12/03/2026');

  const NotificationPlaceholder({
    required this.key,
    required this.label,
    required this.sample,
  });

  final String key;
  final String label;
  final String sample;

  String get token => '{$key}';

  /// Dados fictícios usados na pré-visualização ao vivo.
  static const Map<String, String> sampleValues = {
    'cliente': 'Maria Silva',
    'os': '1042',
    'aparelho': 'Micro-ondas Brastemp',
    'valor': r'R$ 180,00',
    'saldo': r'R$ 130,00',
    'acessorios': 'carregador, capa e película',
    'defeito': 'Não liga',
    'laudo': 'Troca da placa principal',
    'garantia': '12/03/2026',
  };
}

/// Troca os placeholders conhecidos pelos valores de exemplo da prévia.
///
/// Placeholders desconhecidos (ou com erro de digitação) permanecem visíveis,
/// como no renderer da API, para o usuário perceber o token inválido.
String renderNotificationTemplatePreview(
  String body, {
  Map<String, String> values = NotificationPlaceholder.sampleValues,
}) {
  var rendered = body;
  for (final entry in values.entries) {
    rendered = rendered.replaceAll('{${entry.key}}', entry.value);
  }
  return rendered;
}
