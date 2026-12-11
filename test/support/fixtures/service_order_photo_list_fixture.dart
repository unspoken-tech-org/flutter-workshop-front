import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';

/// Foto tipada com defaults do contrato (UTC).
ServiceOrderPhoto buildPhoto({
  int id = 1,
  PhotoCategory category = PhotoCategory.entrada,
  String? technicianName = 'Carlos',
  DateTime? createdAt,
  DateTime? urlExpiresAt,
}) => ServiceOrderPhoto(
  id: id,
  category: category,
  technician: technicianName == null
      ? null
      : PhotoTechnician(id: 3, name: technicianName),
  createdAt: createdAt ?? DateTime.utc(2026, 11, 20, 12, id),
  width: 1600,
  height: 1200,
  sizeBytes: 230000,
  url: 'https://storage.test/p/$id.webp',
  thumbnailUrl: 'https://storage.test/t/$id.webp',
  urlExpiresAt: urlExpiresAt ?? DateTime.utc(2100),
);

ServiceOrderPhotoList buildPhotoList({
  List<ServiceOrderPhoto> items = const [],
  List<PhotoDeletion> deletions = const [],
  int max = 8,
}) => ServiceOrderPhotoList(
  count: items.length,
  max: max,
  items: items,
  deletions: deletions,
);

/// 3 Entrada, 2 Defeito e 1 Pronto (como no protótipo aprovado).
List<ServiceOrderPhoto> samplePhotos({int count = 6}) {
  const categories = [
    PhotoCategory.entrada,
    PhotoCategory.entrada,
    PhotoCategory.entrada,
    PhotoCategory.defeito,
    PhotoCategory.defeito,
    PhotoCategory.pronto,
    PhotoCategory.pronto,
    PhotoCategory.pronto,
  ];
  return [
    for (var i = 0; i < count; i++)
      buildPhoto(
        id: 101 + i,
        category: categories[i],
        technicianName: i == 3 || i == 4 ? 'Rafael' : 'Carlos',
      ),
  ];
}

PhotoDeletion buildDeletion({
  PhotoCategory category = PhotoCategory.defeito,
  String? technicianName = 'Rafael',
  DateTime? deletedAt,
}) => PhotoDeletion(
  category: category,
  technician: technicianName == null
      ? null
      : PhotoTechnician(id: 4, name: technicianName),
  deletedAt: deletedAt ?? DateTime.utc(2026, 11, 22, 17, 52),
);
