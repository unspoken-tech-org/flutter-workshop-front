/// Item do catálogo a verificar em `POST /v1/catalogs/similar`.
enum CatalogKind {
  type('TYPE'),
  brand('BRAND'),
  model('MODEL');

  const CatalogKind(this.apiValue);

  final String apiValue;
}

/// Registro já cadastrado, com a quantidade de aparelhos que o usam.
class CatalogMatch {
  final int id;
  final String name;
  final int deviceCount;

  const CatalogMatch({
    required this.id,
    required this.name,
    required this.deviceCount,
  });

  factory CatalogMatch.fromJson(Map<String, dynamic> json) => CatalogMatch(
    id: json['id'] as int,
    name: json['name'] as String,
    deviceCount: json['deviceCount'] as int? ?? 0,
  );
}

/// Resposta de `POST /v1/catalogs/similar`: com [existing] preenchido o nome
/// já está cadastrado; senão, [similar] traz os parecidos na ordem da API.
class CatalogSimilarity {
  final CatalogMatch? existing;
  final List<CatalogMatch> similar;

  const CatalogSimilarity({this.existing, this.similar = const []});

  factory CatalogSimilarity.fromJson(Map<String, dynamic> json) {
    final existing = json['existing'] as Map<String, dynamic>?;
    final similar = json['similar'] as List<dynamic>? ?? const [];
    return CatalogSimilarity(
      existing: existing == null ? null : CatalogMatch.fromJson(existing),
      similar: similar
          .map((item) => CatalogMatch.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
