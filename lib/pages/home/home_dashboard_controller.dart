import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';

class HomeDashboardController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  HomeDashboardController({
    required ServiceOrderRepository serviceOrderRepository,
    required CustomerDeviceRepository customerDeviceRepository,
  }) : _serviceOrderRepository = serviceOrderRepository,
       _customerDeviceRepository = customerDeviceRepository {
    loadCommand = Command<void, void>(_load)..addListener(notifyListeners);
  }

  final ServiceOrderRepository _serviceOrderRepository;
  final CustomerDeviceRepository _customerDeviceRepository;

  late final Command<void, void> loadCommand;

  DeviceStatistics? _statistics;
  List<ServiceOrderSummary> _recentOrders = const [];
  int _duplicateGroupsCount = 0;
  int _attentionOverlapCount = 0;

  DeviceStatistics? get statistics => _statistics;
  List<ServiceOrderSummary> get recentOrders => _recentOrders;
  int get duplicateGroupsCount => _duplicateGroupsCount;

  /// OS abertas urgentes **e** em revisão: descontadas de [attentionCount]
  /// para não contar a mesma OS duas vezes.
  int get attentionOverlapCount => _attentionOverlapCount;

  /// Soma dos seis status abertos (`StatusEnum.openValues`).
  int get openOrdersCount {
    final stats = _statistics;
    if (stats == null) return 0;
    return stats.novo.total +
        stats.emAndamento.total +
        stats.aguardando.total +
        stats.aprovado.total +
        stats.naoAprovado.total +
        stats.pronto.total;
  }

  /// `URGENTE.total + REVISAO.total − X`, onde X é a interseção de OS abertas
  /// urgentes e em revisão. X falhando vale 0 (sem erro extra na tela).
  int get attentionCount {
    final stats = _statistics;
    if (stats == null) return 0;
    final count =
        stats.urgente.total + stats.revisao.total - _attentionOverlapCount;
    return count < 0 ? 0 : count;
  }

  int get readyForDeliveryCount => _statistics?.pronto.total ?? 0;

  /// `ENTREGUE.lastMonth + DESCARTADO.lastMonth` (últimos 30 dias aproximados).
  int get closedInLast30DaysCount {
    final stats = _statistics;
    if (stats == null) return 0;
    return stats.entregue.lastMonth + stats.descartado.lastMonth;
  }

  bool get isLoading => loadCommand.running;

  Future<void> load() => loadCommand.execute(null);

  Future<Result<void>> _load(void _) async {
    final statsFuture = _serviceOrderRepository.getStatistics();
    final ordersFuture = _serviceOrderRepository.list(
      const ServiceOrderQuery(page: 0, size: 8, sort: 'entryDate,desc'),
    );
    final duplicatesFuture = _customerDeviceRepository.findDuplicateCandidates(
      page: 0,
      size: 1,
    );
    final attentionOverlapFuture = _serviceOrderRepository.list(
      ServiceOrderQuery(
        status: StatusEnum.openValues,
        urgency: true,
        revision: true,
        size: 1,
      ),
    );

    final statsRes = await statsFuture;
    final ordersRes = await ordersFuture;
    final dupRes = await duplicatesFuture;
    final overlapRes = await attentionOverlapFuture;

    if (statsRes case Ok(:final value)) {
      _statistics = value;
    } else if (statsRes case Err(:final failure)) {
      emitFailure(failure, 'Não foi possível carregar as estatísticas.');
    }

    if (ordersRes case Ok(:final value)) {
      _recentOrders = value.content;
    } else if (ordersRes case Err(:final failure)) {
      emitFailure(failure, 'Não foi possível carregar as OS recentes.');
    }

    if (dupRes case Ok(:final value)) {
      _duplicateGroupsCount = value.totalElements;
    }

    // A interseção é só um ajuste do indicador: falha vira 0, sem toast.
    _attentionOverlapCount = switch (overlapRes) {
      Ok(:final value) => value.totalElements,
      Err() => 0,
    };

    notifyListeners();
    return const Ok(null);
  }

  @override
  void dispose() {
    loadCommand.dispose();
    super.dispose();
  }
}
