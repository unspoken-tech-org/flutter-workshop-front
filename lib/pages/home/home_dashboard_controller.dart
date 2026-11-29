import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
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

  DeviceStatistics? get statistics => _statistics;
  List<ServiceOrderSummary> get recentOrders => _recentOrders;
  int get duplicateGroupsCount => _duplicateGroupsCount;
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

    final statsRes = await statsFuture;
    final ordersRes = await ordersFuture;
    final dupRes = await duplicatesFuture;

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

    notifyListeners();
    return const Ok(null);
  }

  @override
  void dispose() {
    loadCommand.dispose();
    super.dispose();
  }
}
