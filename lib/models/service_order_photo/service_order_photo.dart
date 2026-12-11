/// Fotos da OS (F2). Datas de foto chegam em UTC (`Z`) e ficam em UTC nos
/// modelos; a UI converte para o horário local.
enum PhotoCategory {
  entrada('ENTRADA'),
  defeito('DEFEITO'),
  pronto('PRONTO');

  const PhotoCategory(this.dbName);

  final String dbName;

  static PhotoCategory fromDbName(String value) =>
      values.firstWhere((c) => c.dbName == value);
}

DateTime _utc(Object? value) => DateTime.parse(value! as String).toUtc();

/// Técnico resumido (`{ id, name }`) da foto ou da exclusão.
class PhotoTechnician {
  const PhotoTechnician({required this.id, required this.name});

  factory PhotoTechnician.fromJson(Map<String, dynamic> json) =>
      PhotoTechnician(id: json['id'] as int, name: json['name'] as String);

  final int id;
  final String name;
}

/// Foto confirmada, com URLs assinadas válidas até [urlExpiresAt].
class ServiceOrderPhoto {
  const ServiceOrderPhoto({
    required this.id,
    required this.category,
    required this.technician,
    required this.createdAt,
    required this.width,
    required this.height,
    required this.sizeBytes,
    required this.url,
    required this.thumbnailUrl,
    required this.urlExpiresAt,
  });

  factory ServiceOrderPhoto.fromJson(Map<String, dynamic> json) {
    final technician = json['technician'];
    return ServiceOrderPhoto(
      id: json['id'] as int,
      category: PhotoCategory.fromDbName(json['category'] as String),
      technician: technician == null
          ? null
          : PhotoTechnician.fromJson(technician as Map<String, dynamic>),
      createdAt: _utc(json['createdAt']),
      width: json['width'] as int,
      height: json['height'] as int,
      sizeBytes: json['sizeBytes'] as int,
      url: json['url'] as String,
      thumbnailUrl: json['thumbnailUrl'] as String,
      urlExpiresAt: _utc(json['urlExpiresAt']),
    );
  }

  final int id;
  final PhotoCategory category;
  final PhotoTechnician? technician;
  final DateTime createdAt;
  final int width;
  final int height;
  final int sizeBytes;
  final String url;
  final String thumbnailUrl;
  final DateTime urlExpiresAt;
}

/// Registro de uma foto excluída (o técnico pode faltar).
class PhotoDeletion {
  const PhotoDeletion({
    required this.category,
    required this.technician,
    required this.deletedAt,
  });

  factory PhotoDeletion.fromJson(Map<String, dynamic> json) {
    final technician = json['technician'];
    return PhotoDeletion(
      category: PhotoCategory.fromDbName(json['category'] as String),
      technician: technician == null
          ? null
          : PhotoTechnician.fromJson(technician as Map<String, dynamic>),
      deletedAt: _utc(json['deletedAt']),
    );
  }

  final PhotoCategory category;
  final PhotoTechnician? technician;
  final DateTime deletedAt;
}

/// `GET /v1/service-orders/{id}/photos`.
class ServiceOrderPhotoList {
  const ServiceOrderPhotoList({
    required this.count,
    required this.max,
    required this.items,
    required this.deletions,
  });

  factory ServiceOrderPhotoList.fromJson(Map<String, dynamic> json) =>
      ServiceOrderPhotoList(
        count: json['count'] as int,
        max: json['max'] as int,
        items: (json['items'] as List<dynamic>)
            .map((e) => ServiceOrderPhoto.fromJson(e as Map<String, dynamic>))
            .toList(),
        deletions: ((json['deletions'] as List<dynamic>?) ?? const [])
            .map((e) => PhotoDeletion.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  final int count;
  final int max;
  final List<ServiceOrderPhoto> items;
  final List<PhotoDeletion> deletions;
}

/// Corpo da intenção de envio (`POST .../photos`).
class PhotoIntentRequest {
  const PhotoIntentRequest({
    required this.category,
    required this.technicianId,
    required this.contentType,
    required this.sizeBytes,
    required this.thumbnailSizeBytes,
    required this.width,
    required this.height,
  });

  final PhotoCategory category;
  final int technicianId;
  final String contentType;
  final int sizeBytes;
  final int thumbnailSizeBytes;
  final int width;
  final int height;

  Map<String, dynamic> toJson() => {
    'category': category.dbName,
    'technicianId': technicianId,
    'contentType': contentType,
    'sizeBytes': sizeBytes,
    'thumbnailSizeBytes': thumbnailSizeBytes,
    'width': width,
    'height': height,
  };
}

/// Resposta `201` da intenção: URLs assinadas para o PUT direto no storage.
class PhotoUploadIntent {
  const PhotoUploadIntent({
    required this.photoId,
    required this.uploadUrl,
    required this.thumbnailUploadUrl,
    required this.requiredHeaders,
    required this.expiresAt,
  });

  factory PhotoUploadIntent.fromJson(Map<String, dynamic> json) =>
      PhotoUploadIntent(
        photoId: json['photoId'] as int,
        uploadUrl: json['uploadUrl'] as String,
        thumbnailUploadUrl: json['thumbnailUploadUrl'] as String,
        requiredHeaders: (json['requiredHeaders'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as String),
        ),
        expiresAt: _utc(json['expiresAt']),
      );

  final int photoId;
  final String uploadUrl;
  final String thumbnailUploadUrl;
  final Map<String, String> requiredHeaders;
  final DateTime expiresAt;
}
