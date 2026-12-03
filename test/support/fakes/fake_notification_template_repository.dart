import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';

/// Fake tipado de [NotificationTemplateRepository].
///
/// Leituras devolvem [listResult] por padrão; escritas precisam de [onUpdate]
/// configurado para o teste afirmar o payload enviado.
class FakeNotificationTemplateRepository extends Fake
    implements NotificationTemplateRepository {
  FakeNotificationTemplateRepository({
    this.listResult = const Ok([]),
    this.onList,
    this.onUpdate,
  });

  Result<List<NotificationTemplate>> listResult;
  Future<Result<List<NotificationTemplate>>> Function()? onList;
  Future<Result<NotificationTemplate>> Function(
    String key,
    NotificationTemplateUpdate update,
  )?
  onUpdate;

  int listCalls = 0;
  final List<({String key, NotificationTemplateUpdate update})> updates = [];

  @override
  Future<Result<List<NotificationTemplate>>> list() async {
    listCalls++;
    if (onList != null) return onList!();
    return listResult;
  }

  @override
  Future<Result<NotificationTemplate>> find(String key) {
    throw UnimplementedError(
      'FakeNotificationTemplateRepository.find não configurado',
    );
  }

  @override
  Future<Result<NotificationTemplate>> update(
    String key,
    NotificationTemplateUpdate update,
  ) async {
    updates.add((key: key, update: update));
    if (onUpdate != null) return onUpdate!(key, update);
    throw UnimplementedError(
      'FakeNotificationTemplateRepository.update não configurado',
    );
  }
}
