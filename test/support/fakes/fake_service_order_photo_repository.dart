import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';

/// Fake da lista, exclusão e envio de fotos; registra as chamadas (em
/// [calls], na ordem, as do envio).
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
    calls.add('delete:$photoId');
    final handler = onDelete;
    if (handler == null) return Future.value(const Ok(null));
    return handler(orderId, photoId, technicianId);
  }

  /// `intent`, `put:<url>`, `confirm:<photoId>`, `delete:<photoId>`,
  /// `forget:<localId>`, na ordem.
  final List<String> calls = [];
  final List<({PhotoIntentRequest request, String localUploadId})> intentCalls =
      [];

  Future<Result<PhotoUploadIntent>> Function(
    PhotoIntentRequest request,
    String localUploadId,
  )?
  onCreateIntent;

  Future<Result<void>> Function(
    String url,
    Uint8List bytes,
    void Function(int sent, int total)? onProgress,
  )?
  onUpload;

  Future<Result<ServiceOrderPhoto>> Function(int photoId)? onConfirm;

  @override
  Future<Result<PhotoUploadIntent>> createIntent(
    int orderId,
    PhotoIntentRequest request, {
    required String localUploadId,
  }) {
    calls.add('intent');
    intentCalls.add((request: request, localUploadId: localUploadId));
    return onCreateIntent!(request, localUploadId);
  }

  @override
  Future<Result<void>> uploadToStorage(
    String url,
    Uint8List bytes, {
    required Map<String, String> requiredHeaders,
    required String localUploadId,
    void Function(int sent, int total)? onProgress,
  }) {
    calls.add('put:$url');
    final handler = onUpload;
    if (handler == null) return Future.value(const Ok(null));
    return handler(url, bytes, onProgress);
  }

  @override
  Future<Result<ServiceOrderPhoto>> confirm(int orderId, int photoId) {
    calls.add('confirm:$photoId');
    return onConfirm!(photoId);
  }

  @override
  void forgetIntent(String localUploadId) => calls.add('forget:$localUploadId');
}
