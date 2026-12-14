/// Seção em que o detalhe da OS abre, via `?section=` na rota.
///
/// Hoje só `photos`, usada pela leitura do QR no celular.
enum OrderDetailsSection {
  photos('photos');

  const OrderDetailsSection(this.queryValue);

  /// Valor estável no parâmetro `section` da rota.
  final String queryValue;

  static const String queryParameter = 'section';

  static OrderDetailsSection? tryParse(String? value) {
    for (final section in values) {
      if (section.queryValue == value) return section;
    }
    return null;
  }

  static OrderDetailsSection? fromUri(Uri uri) =>
      tryParse(uri.queryParameters[queryParameter]);
}
