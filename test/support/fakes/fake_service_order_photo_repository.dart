import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';

/// Fake da lista/exclusão de fotos; registra as chamadas.
class FakeServiceOrderPhotoRepository extends Fake
    implements ServiceOrderPhotoRepository {
  FakeServiceOrderPhotoRepository({
    ServiceOrderPhotoList list = const ServiceOrderPhotoList(
      count: 0,
      max: 8,
      items: [],
      deletions: [],
    ),
  }) {
    onList = (_, _) async => Ok(Modified(list, '"v1"'));
  }

  late Future<Result<Conditional<ServiceOrderPhotoList>>> Function(
    int orderId,
    String? etag,
  )
  onList;

  Future<Result<void>> Function(int orderId, int photoId, int? technicianId)?
  onDelete;

  /// `etag` de cada leitura, na ordem.
  final List<String?> listCalls = [];

  /// `silent` de cada leitura, na ordem.
  final List<bool> listSilent = [];
  final List<({int photoId, int? technicianId})> deleteCalls = [];

  @override
  Future<Result<Conditional<ServiceOrderPhotoList>>> list(
    int orderId, {
    String? etag,
    bool silent = false,
  }) {
    listCalls.add(etag);
    listSilent.add(silent);
    return onList(orderId, etag);
  }

  @override
  Future<Result<void>> delete(int orderId, int photoId, {int? technicianId}) {
    deleteCalls.add((photoId: photoId, technicianId: technicianId));
    final handler = onDelete;
    if (handler == null) return Future.value(const Ok(null));
    return handler(orderId, photoId, technicianId);
  }
}
