/// Valores oferecidos no cadastro do cliente (pessoa física).
const List<String> customerGenderItems = ['Masculino', 'Feminino', 'Outro'];

/// Rótulo de exibição do sexo do cliente.
///
/// O cadastro grava `Masculino`/`Feminino`/`Outro`, mas a base legada guarda
/// `MALE`/`FEMALE`/`OTHER` e, em alguns casos, a inicial (`M`/`F`/`O`). Vazio
/// ou desconhecido devolve `null` (cliente sem sexo, como CNPJ).
String? customerGenderLabel(String raw) {
  switch (raw.trim().toUpperCase()) {
    case 'MALE':
    case 'MASCULINO':
    case 'M':
      return 'Masculino';
    case 'FEMALE':
    case 'FEMININO':
    case 'F':
      return 'Feminino';
    case 'OTHER':
    case 'OUTRO':
    case 'O':
      return 'Outro';
    default:
      return null;
  }
}
