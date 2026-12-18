import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/validation/catalog_validation_error.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_detail.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';

class CustomerDevicesController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  CustomerDevicesController({
    required this.customerId,
    required CustomerDeviceRepository customerDeviceRepository,
  }) : _repo = customerDeviceRepository {
    loadCommand = Command<void, List<CustomerDeviceSummary>>(_load)
      ..addListener(notifyListeners);
    createCommand = Command<CreateCustomerDeviceInput, CustomerDeviceDetail>(
      _create,
    )..addListener(notifyListeners);
    updateCommand =
        Command<({int deviceId, UpdateCustomerDeviceInput input}), void>(
          _update,
        )..addListener(notifyListeners);
    mergeCommand = Command<({int targetId, List<int> sourceIds}), void>(_merge)
      ..addListener(notifyListeners);
  }

  final int customerId;
  final CustomerDeviceRepository _repo;

  late final Command<void, List<CustomerDeviceSummary>> loadCommand;
  late final Command<CreateCustomerDeviceInput, CustomerDeviceDetail>
  createCommand;
  late final Command<({int deviceId, UpdateCustomerDeviceInput input}), void>
  updateCommand;
  late final Command<({int targetId, List<int> sourceIds}), void> mergeCommand;

  List<CustomerDeviceSummary> _devices = const [];
  List<CustomerDeviceSummary> get devices => _devices;
  bool get isLoading => loadCommand.running;

  final Map<int, CustomerDeviceDetail> _detailsByDeviceId = {};
  final Map<int, AppFailure> _detailErrors = {};
  final Set<int> _loadingDetailIds = {};

  CustomerDeviceDetail? detailFor(int deviceId) => _detailsByDeviceId[deviceId];
  AppFailure? detailErrorFor(int deviceId) => _detailErrors[deviceId];
  bool isLoadingDetail(int deviceId) => _loadingDetailIds.contains(deviceId);

  int get totalOrdersCount =>
      _devices.fold<int>(0, (sum, d) => sum + d.orderCount);

  int get duplicateDevicesCount =>
      _devices.where((d) => d.duplicateCandidateIds.isNotEmpty).length;

  Future<void> load() => loadCommand.execute(null);

  Future<void> loadDeviceDetail(int deviceId, {bool force = false}) async {
    if (!force && _detailsByDeviceId.containsKey(deviceId)) return;
    if (_loadingDetailIds.contains(deviceId)) return;

    _loadingDetailIds.add(deviceId);
    notifyListeners();

    final result = await _repo.getById(deviceId);
    _loadingDetailIds.remove(deviceId);
    switch (result) {
      case Ok(:final value):
        _detailsByDeviceId[deviceId] = value;
        _detailErrors.remove(deviceId);
      case Err(:final failure):
        _detailErrors[deviceId] = failure;
        emitFailure(
          failure,
          'Não foi possível carregar o histórico completo de OS do aparelho.',
        );
    }
    notifyListeners();
  }

  Future<Result<List<CustomerDeviceSummary>>> _load(void _) async {
    final result = await _repo.listByCustomer(customerId);
    switch (result) {
      case Ok(:final value):
        _devices = value;
        // Os detalhes expandidos já carregados são mantidos; quem chama
        // `load` na volta de outra rota força a atualização deles
        // (`loadDeviceDetail(force: true)`), sem derrubar o histórico da tela.
        notifyListeners();
        return Ok(value);
      case Err(:final failure):
        emitFailure(
          failure,
          'Não foi possível carregar os aparelhos do cliente.',
        );
        return Err(failure);
    }
  }

  Future<CustomerDeviceDetail?> createDevice(
    CreateCustomerDeviceInput input,
  ) async {
    final res = await createCommand.execute(input);
    return switch (res) {
      Ok(:final value) => value,
      _ => null,
    };
  }

  Future<Result<CustomerDeviceDetail>> _create(
    CreateCustomerDeviceInput input,
  ) async {
    final result = await _repo.create(input);
    switch (result) {
      case Ok(:final value):
        emitSuccess('Aparelho cadastrado com sucesso.');
        await load();
        return Ok(value);
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível cadastrar o aparelho.');
        return Err(failure);
    }
  }

  Future<bool> updateDevice(
    int deviceId,
    UpdateCustomerDeviceInput input,
  ) async {
    final res = await updateCommand.execute((deviceId: deviceId, input: input));
    return res is Ok<void>;
  }

  Future<Result<void>> _update(
    ({int deviceId, UpdateCustomerDeviceInput input}) args,
  ) async {
    final result = await _repo.update(args.deviceId, args.input);
    switch (result) {
      case Ok():
        emitSuccess('Aparelho atualizado com sucesso.');
        await load();
        return const Ok(null);
      case Err(:final failure):
        final catalogError = catalogValidationErrorMessage(failure);
        if (catalogError != null) {
          emitError(catalogError);
        } else {
          emitFailure(failure, 'Não foi possível atualizar o aparelho.');
        }
        return Err(failure);
    }
  }

  Future<bool> mergeDevices({
    required int targetId,
    required List<int> sourceIds,
  }) async {
    final res = await mergeCommand.execute((
      targetId: targetId,
      sourceIds: sourceIds,
    ));
    return res is Ok<void>;
  }

  Future<Result<void>> _merge(
    ({int targetId, List<int> sourceIds}) args,
  ) async {
    final result = await _repo.merge(
      args.targetId,
      MergeCustomerDevicesInput(sourceIds: args.sourceIds),
    );
    switch (result) {
      case Ok():
        emitSuccess('Aparelhos unificados com sucesso.');
        await load();
        return const Ok(null);
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível unificar os aparelhos.');
        return Err(failure);
    }
  }

  @override
  void dispose() {
    loadCommand.dispose();
    createCommand.dispose();
    updateCommand.dispose();
    mergeCommand.dispose();
    super.dispose();
  }
}
