/// JSON da API de fotos da OS, com defaults do contrato.
Map<String, dynamic> photoItemJson({
  int id = 41,
  String category = 'DEFEITO',
}) => {
  'id': id,
  'category': category,
  'technician': {'id': 3, 'name': 'Carlos'},
  'createdAt': '2026-12-08T21:58:00Z',
  'width': 1600,
  'height': 1200,
  'sizeBytes': 231044,
  'url': 'https://storage.test/p/$id',
  'thumbnailUrl': 'https://storage.test/t/$id',
  'urlExpiresAt': '2026-12-08T22:13:00Z',
};

Map<String, dynamic> photoListJson() => {
  'count': 1,
  'max': 8,
  'items': [photoItemJson()],
  'deletions': [
    {
      'category': 'ENTRADA',
      'technician': {'id': 3, 'name': 'Carlos'},
      'deletedAt': '2026-12-09T10:02:00Z',
    },
    {
      'category': 'PRONTO',
      'technician': null,
      'deletedAt': '2026-12-09T11:00:00Z',
    },
  ],
};

Map<String, dynamic> photoIntentJson({
  int photoId = 41,
  String expiresAt = '2026-12-08T22:10:00Z',
}) => {
  'photoId': photoId,
  'uploadUrl': 'https://storage.test/up/$photoId',
  'thumbnailUploadUrl': 'https://storage.test/up/$photoId-thumb',
  'requiredHeaders': {'Content-Type': 'image/webp', 'Content-Length': '231044'},
  'expiresAt': expiresAt,
};
