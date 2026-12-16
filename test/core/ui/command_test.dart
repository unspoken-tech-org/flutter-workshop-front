import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';

void main() {
  group('Command', () {
    test('começa ociosa, sem resultado e sem erro', () {
      final command = Command<int, int>((n) async => Ok(n));

      expect(command.running, isFalse);
      expect(command.result, isNull);
      expect(command.error, isNull);
    });

    test('running fica true durante a ação e o resultado é guardado', () async {
      final blocker = Completer<Result<int>>();
      final command = Command<int, int>((_) => blocker.future);
      final states = <bool>[];
      command.addListener(() => states.add(command.running));

      final pending = command.execute(1);
      expect(command.running, isTrue);

      blocker.complete(const Ok(7));
      final result = await pending;

      expect(result, isA<Ok<int>>());
      expect((command.result as Ok<int>).value, 7);
      expect(command.running, isFalse);
      expect(states, [true, false]);
    });

    test('falha fica em result/error e limpa na próxima execução', () async {
      var fail = true;
      final blocker = Completer<Result<int>>();
      final command = Command<int, int>(
        (_) =>
            fail ? Future.value(const Err(NetworkFailure())) : blocker.future,
      );

      await command.execute(0);
      expect(command.error, isA<NetworkFailure>());

      fail = false;
      final pending = command.execute(0);
      expect(command.result, isNull);
      expect(command.error, isNull);
      blocker.complete(const Ok(1));
      await pending;
    });

    test('segunda execução durante a primeira é ignorada', () async {
      final blocker = Completer<Result<int>>();
      var calls = 0;
      final command = Command<int, int>((_) {
        calls++;
        return blocker.future;
      });

      final first = command.execute(0);
      final second = await command.execute(0);

      expect(second, isNull);
      expect(calls, 1);
      blocker.complete(const Ok(1));
      await first;
    });

    test('running volta a false mesmo quando a ação lança', () async {
      final command = Command<int, int>((_) => throw StateError('boom'));

      await expectLater(command.execute(0), throwsStateError);

      expect(command.running, isFalse);
    });
  });

  group('LatestCommand', () {
    test(
      'segunda chamada roda e a primeira terminando por último é descartada',
      () async {
        final first = Completer<Result<int>>();
        final second = Completer<Result<int>>();
        final actions = <int>[];
        final results = <(int, Result<int>)>[];
        final command = LatestCommand<int, int>((argument) {
          actions.add(argument);
          return argument == 1 ? first.future : second.future;
        }, onResult: (argument, result) => results.add((argument, result)));
        addTearDown(command.dispose);
        var notifications = 0;
        command.addListener(() => notifications++);

        final pendingFirst = command.execute(1);
        final pendingSecond = command.execute(2);
        expect(actions, [1, 2]);
        expect(command.running, isTrue);

        second.complete(const Ok(2));
        expect(await pendingSecond, isA<Ok<int>>());
        expect((command.result as Ok<int>).value, 2);
        expect(results.length, 1);
        expect(results.single.$1, 2);
        expect(command.running, isFalse);
        final settledNotifications = notifications;

        first.complete(const Ok(1));
        expect(await pendingFirst, isNull);
        expect((command.result as Ok<int>).value, 2);
        expect(results.length, 1);
        expect(command.running, isFalse);
        expect(notifications, settledNotifications);
      },
    );

    test(
      'primeira terminando antes não encerra running nem chama onResult',
      () async {
        final first = Completer<Result<int>>();
        final second = Completer<Result<int>>();
        final results = <(int, Result<int>)>[];
        final command = LatestCommand<int, int>(
          (argument) => argument == 1 ? first.future : second.future,
          onResult: (argument, result) => results.add((argument, result)),
        );
        addTearDown(command.dispose);
        var notifications = 0;
        command.addListener(() => notifications++);

        final pendingFirst = command.execute(1);
        final pendingSecond = command.execute(2);
        final beforeFirstSettles = notifications;

        first.complete(const Ok(1));
        expect(await pendingFirst, isNull);
        expect(command.running, isTrue);
        expect(command.result, isNull);
        expect(results, isEmpty);
        expect(notifications, beforeFirstSettles);

        second.complete(const Ok(2));
        expect(await pendingSecond, isA<Ok<int>>());
        expect(command.running, isFalse);
        expect((command.result as Ok<int>).value, 2);
        expect(results.map((r) => r.$1), [2]);
      },
    );

    test(
      'falha de chamada superada retorna null e não chama onResult',
      () async {
        final first = Completer<Result<int>>();
        final second = Completer<Result<int>>();
        final results = <(int, Result<int>)>[];
        final command = LatestCommand<int, int>(
          (argument) => argument == 1 ? first.future : second.future,
          onResult: (argument, result) => results.add((argument, result)),
        );
        addTearDown(command.dispose);

        final pendingFirst = command.execute(1);
        final pendingSecond = command.execute(2);
        first.complete(const Err(NetworkFailure()));
        expect(await pendingFirst, isNull);
        expect(results, isEmpty);
        expect(command.running, isTrue);

        second.complete(const Ok(2));
        await pendingSecond;
        expect(results.map((r) => r.$1), [2]);
      },
    );

    test('onResult roda antes de running ficar false e dos ouvintes', () async {
      final order = <String>[];
      late final LatestCommand<int, int> command;
      command = LatestCommand<int, int>(
        (argument) async => Ok(argument),
        onResult: (_, _) => order.add('onResult:${command.running}'),
      );
      addTearDown(command.dispose);
      command.addListener(() {
        if (!command.running) order.add('listener:${command.running}');
      });

      await command.execute(1);

      expect(order, ['onResult:true', 'listener:false']);
    });

    test('chamada iniciada dentro de onResult mantém running', () async {
      final second = Completer<Result<int>>();
      Future<Result<int>?>? pendingSecond;
      late final LatestCommand<int, int> command;
      command = LatestCommand<int, int>(
        (argument) async => argument == 1 ? const Ok(1) : second.future,
        onResult: (argument, _) {
          if (argument == 1) pendingSecond = command.execute(2);
        },
      );
      addTearDown(command.dispose);

      await command.execute(1);
      expect(command.running, isTrue);

      second.complete(const Ok(2));
      await pendingSecond;
      expect(command.running, isFalse);
      expect((command.result as Ok<int>).value, 2);
    });

    test('exceção na chamada mais recente reseta running e propaga', () async {
      final command = LatestCommand<int, int>(
        (_) => throw StateError('boom'),
        onResult: (_, _) {},
      );
      addTearDown(command.dispose);

      await expectLater(command.execute(0), throwsStateError);

      expect(command.running, isFalse);
    });

    test('dispose no meio de uma chamada não chama onResult', () async {
      final blocker = Completer<Result<int>>();
      var onResultCalls = 0;
      final command = LatestCommand<int, int>(
        (_) => blocker.future,
        onResult: (_, _) => onResultCalls++,
      );

      final pending = command.execute(1);
      command.dispose();
      blocker.complete(const Ok(1));

      expect(await pending, isNull);
      expect(onResultCalls, 0);
      expect(command.result, isNull);
    });
  });
}
