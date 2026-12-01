import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/logging/log_sanitizer.dart';
import 'package:flutter_workshop_front/core/logging/log_sink.dart';

class _MemorySink implements LogSink {
  final List<String> lines = [];

  @override
  String? get directoryPath => '/tmp/logs';

  @override
  void write(String line) => lines.add(line);

  @override
  Future<void> flush() async {}
}

class _ThrowingSink implements LogSink {
  @override
  String? get directoryPath => throw const FileSystemLikeException();

  @override
  void write(String line) => throw const FileSystemLikeException();

  @override
  Future<void> flush() async => throw const FileSystemLikeException();
}

class FileSystemLikeException implements Exception {
  const FileSystemLikeException();
}

void main() {
  late LogLevel originalLevel;
  late bool originalMirror;

  setUp(() {
    originalLevel = AppLogger.minLevel;
    originalMirror = AppLogger.mirrorToConsole;
    AppLogger.mirrorToConsole = false;
  });

  tearDown(() {
    AppLogger.minLevel = originalLevel;
    AppLogger.mirrorToConsole = originalMirror;
    AppLogger.setSinkForTesting(const NoopLogSink());
    AppLogger.setOpenDirectoryForTesting(null);
  });

  group('AppLogger', () {
    test('filters lines below minLevel', () {
      final sink = _MemorySink();
      AppLogger.setSinkForTesting(sink);
      AppLogger.minLevel = LogLevel.info;

      AppLogger.debug('Test', 'hidden');
      AppLogger.info('Test', 'shown');
      AppLogger.error('Test', 'failure', error: StateError('boom'));

      expect(sink.lines, hasLength(2));
      expect(sink.lines[0], contains('INFO    [Test] shown'));
      expect(sink.lines[1], contains('ERROR   [Test] failure | StateError'));
    });

    test('redacts secrets and customer data in messages', () {
      final sink = _MemorySink();
      AppLogger.setSinkForTesting(sink);

      AppLogger.info('Test', 'Authorization: Bearer abc.def.ghi');

      expect(sink.lines.single, isNot(contains('abc.def.ghi')));
    });

    test('never throws when the sink fails', () async {
      AppLogger.setSinkForTesting(_ThrowingSink());

      expect(() => AppLogger.info('Test', 'line'), returnsNormally);
      expect(
        () => AppLogger.error(
          'Test',
          'line',
          error: Exception('x'),
          stackTrace: StackTrace.current,
        ),
        returnsNormally,
      );
      await expectLater(AppLogger.flush(), completes);
    });

    test('ignores repeated open requests while one is in progress', () async {
      final sink = _MemorySink();
      AppLogger.setSinkForTesting(sink);
      final release = Completer<bool>();
      final opened = <String>[];
      AppLogger.setOpenDirectoryForTesting((path) {
        opened.add(path);
        return release.future;
      });

      final first = AppLogger.openLogDirectory();
      await Future<void>.delayed(Duration.zero);
      final second = await AppLogger.openLogDirectory();
      release.complete(true);

      expect(await first, isTrue);
      expect(second, isTrue);
      expect(opened, ['/tmp/logs']);
      expect(
        sink.lines.where((l) => l.contains('ignored: already in progress')),
        hasLength(1),
      );
      expect(
        sink.lines.last,
        matches(RegExp(r'launch returned after \d+ms \(opened=true\)')),
      );

      // Once finished, a new request opens the folder again.
      AppLogger.setOpenDirectoryForTesting((path) async {
        opened.add(path);
        return true;
      });
      expect(await AppLogger.openLogDirectory(), isTrue);
      expect(opened, hasLength(2));
    });
  });

  group('LogSanitizer', () {
    test('redacts tokens, keys and query strings', () {
      const jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.c2lnbmF0dXJlLXZhbHVl';
      final result = LogSanitizer.redact(
        'Authorization: Bearer $jwt x-api-key=sk_live_123 '
        'refreshToken: "r3fr3sh" GET https://api.test/customers?name=Maria',
      );

      expect(result, isNot(contains(jwt)));
      expect(result, isNot(contains('sk_live_123')));
      expect(result, isNot(contains('r3fr3sh')));
      expect(result, isNot(contains('Maria')));
      expect(result, contains('https://api.test/customers?[REDACTED]'));
    });

    test('redacts e-mail, CPF and phone numbers', () {
      final result = LogSanitizer.redact(
        'cliente joao.silva@example.com cpf 123.456.789-09 '
        'cpf2 12345678909 tel (11) 98765-4321 tel2 11987654321',
      );

      expect(result, isNot(contains('joao.silva@example.com')));
      expect(result, isNot(contains('123.456.789-09')));
      expect(result, isNot(contains('12345678909')));
      expect(result, isNot(contains('98765-4321')));
      expect(result, isNot(contains('11987654321')));
    });

    test('redacts numeric and alphanumeric CNPJ with and without mask', () {
      final result = LogSanitizer.redact(
        'cnpj 11.222.333/0001-81 cnpj2 11222333000181 '
        'cnpj3 12.ABC.345/01DE-35 cnpj4 12abc34501de35',
      );

      expect(result, isNot(contains('0001-81')));
      expect(result, isNot(contains('11222333000181')));
      expect(result, isNot(contains('01DE-35')));
      expect(result, isNot(contains('12abc34501de35')));
      expect(RegExp(r'\[REDACTED_CNPJ\]').allMatches(result), hasLength(4));
    });

    test('keeps common words and short numbers intact', () {
      const message = 'documento atualizado abcdefghijklmn status=404 total=14';

      expect(LogSanitizer.redact(message), message);
    });

    test('keeps versions and diagnostic numbers intact', () {
      const message =
          'current=1.6.2 latest=1.7.0 status=404 '
          'Download progress: 50% (1048576/2097152 bytes)';

      expect(LogSanitizer.redact(message), message);
    });

    test('summarizes DioException without headers, body or query', () {
      final error = DioException(
        requestOptions: RequestOptions(
          path: 'https://api.test/customers?cpf=12345678909',
          method: 'GET',
          headers: {'Authorization': 'Bearer secret-token'},
        ),
        response: Response<dynamic>(
          requestOptions: RequestOptions(),
          statusCode: 500,
          data: {'name': 'Maria'},
        ),
        type: DioExceptionType.badResponse,
      );

      final description = LogSanitizer.describeError(error);

      expect(
        description,
        'DioException(type=badResponse, status=500, GET /customers)',
      );
    });

    test('truncates long error descriptions', () {
      final description = LogSanitizer.describeError(Exception('x' * 5000));

      expect(description.length, lessThan(LogSanitizer.maxErrorLength + 20));
      expect(description, endsWith('... (truncated)'));
    });
  });
}
