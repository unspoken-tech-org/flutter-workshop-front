class AccessoryItem {
  const AccessoryItem({required this.id, required this.name});

  final int id;
  final String name;

  factory AccessoryItem.fromJson(Map<String, dynamic> json) {
    return AccessoryItem(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
    );
  }
}

class AccessoriesResult {
  const AccessoriesResult({required this.results, required this.suggestions});

  final List<AccessoryItem> results;
  final List<AccessoryItem> suggestions;

  factory AccessoriesResult.fromJson(Map<String, dynamic> json) {
    return AccessoriesResult(
      results: (json['results'] as List<dynamic>? ?? const [])
          .map((e) => AccessoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      suggestions: (json['suggestions'] as List<dynamic>? ?? const [])
          .map((e) => AccessoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
