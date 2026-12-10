/// Ponte entre a página da Nova OS e o passo montado agora. Cada seção
/// registra quem sabe dizer se há algo digitado; a página consulta só na hora
/// de voltar, trocar de passo ou sair.
class NewOrderFormGuard {
  bool Function()? _hasInput;

  /// Registra [hasInput] como o detector do passo montado.
  void attach(bool Function() hasInput) => _hasInput = hasInput;

  /// Remove [hasInput] só se ainda for o registrado: ao trocar de passo, a
  /// seção nova monta antes de a antiga ser descartada.
  void detach(bool Function() hasInput) {
    if (identical(_hasInput, hasInput)) _hasInput = null;
  }

  /// `true` quando o passo montado tem texto ou escolha que seria perdida.
  bool get hasInput => _hasInput?.call() ?? false;
}
