import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Static architecture and test-hygiene guardrails for `flutter-workshop-front`.
///
/// Legacy violations are frozen in explicit baselines so new code cannot
/// introduce regressions while existing code is migrated incrementally.

/// Diretórios já migrados para os tokens de cor (`WsColors`/`WsStatusColors`).
///
/// Em arquivos `.dart` desses diretórios, `Color(0x...)` e `Colors.*` (exceto
/// `Colors.transparent`) falham o ratchet. `lib/core/design/` é a fonte dos
/// tokens e fica isento. Cada WI das Fases 2 e 3 adiciona seus diretórios aqui
/// ao encerrar (PRD §2.7).
const _migratedDirectories = <String>[
  'lib/core',
  'lib/models/auth',
  'lib/models/colors',
  'lib/models/customer',
  'lib/models/customer_device',
  'lib/models/device_brand',
  'lib/models/device_statistics',
  'lib/models/device_type.dart',
  'lib/models/notification_template',
  'lib/models/pageable',
  'lib/models/service_order',
  'lib/models/service_order_photo',
  'lib/models/technician',
  'lib/models/types_brands_models',
  'lib/models/whatsapp',
  'lib/pages/bootstrap_error',
  'lib/pages/config_error',
  'lib/pages/customer_devices/duplicates',
  'lib/pages/customers/all_customers',
  'lib/pages/customers/customer_detail',
  'lib/pages/customers/customer_detail/controllers',
  'lib/pages/customers/customer_register',
  'lib/pages/home',
  'lib/pages/not_found_page.dart',
  'lib/pages/service_orders/details/models',
  'lib/pages/service_orders/details/photos',
  'lib/pages/service_orders/details/service_order_details_controller.dart',
  'lib/pages/service_orders/details/service_order_details_page.dart',
  'lib/pages/service_orders/details/widgets',
  'lib/pages/service_orders/details/widgets/dialogs',
  'lib/pages/service_orders/list',
  'lib/pages/service_orders/new_order',
  'lib/pages/service_orders/new_order/models',
  'lib/pages/service_orders/qr_scanner',
  'lib/pages/settings',
  'lib/pages/setup',
  'lib/pages/splash',
  'lib/repositories/catalog',
  'lib/repositories/customer',
  'lib/repositories/customer_device',
  'lib/repositories/notification_template',
  'lib/repositories/service_order',
  'lib/repositories/service_order_photo',
  'lib/repositories/whatsapp',
  'lib/services/auth',
  'lib/services/color',
  'lib/services/customer',
  'lib/services/customer_contact',
  'lib/services/customer_device',
  'lib/services/device_data',
  'lib/services/notification_template',
  'lib/services/payment',
  'lib/services/service_order',
  'lib/services/service_order_photo',
  'lib/services/technician',
  'lib/services/types_brands_models',
  'lib/services/update',
  'lib/services/whatsapp',
  'lib/widgets/core',
  'lib/widgets/design_system',
  'lib/widgets/form_fields',
  'lib/widgets/service_order/notify_customer_controls.dart',
  'lib/widgets/service_order/payment_visuals.dart',
  'lib/widgets/service_order/ws_order_card.dart',
  'lib/widgets/shared',
];

void main() {
  final root = Directory.current;
  final libDir = Directory('${root.path}/lib');
  final testDir = Directory('${root.path}/test');

  setUpAll(() {
    expect(
      libDir.existsSync(),
      isTrue,
      reason: 'Expected lib/ directory at ${libDir.path}',
    );
    expect(
      testDir.existsSync(),
      isTrue,
      reason: 'Expected test/ directory at ${testDir.path}',
    );
  });

  group('Architecture guardrails', () {
    test(
      'lib/pages/ does not import services/ or package:dio/ (except AuthService and UpdateService)',
      () {
        const allowedServiceImports = <String>{
          'package:flutter_workshop_front/services/auth/auth_service.dart',
          'package:flutter_workshop_front/services/update/update_service.dart',
        };

        final violations = <String>[];
        for (final file in _dartFilesIn('${root.path}/lib/pages')) {
          final relPath = _relativePath(root, file);
          final content = file.readAsStringSync();
          for (final importUri in _extractImports(content)) {
            if (importUri == 'package:dio/dio.dart' ||
                importUri.startsWith('package:dio/')) {
              violations.add('$relPath -> $importUri');
              continue;
            }
            final isServiceImport =
                importUri.startsWith(
                  'package:flutter_workshop_front/services/',
                ) ||
                importUri.contains('/services/') ||
                importUri.startsWith('services/');
            if (isServiceImport && !allowedServiceImports.contains(importUri)) {
              violations.add('$relPath -> $importUri');
            }
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Pages/controllers in lib/pages/ must depend on repositories, '
              'never services/ or package:dio/ directly (only AuthService and '
              'UpdateService are permitted exceptions).',
        );
      },
    );

    test(
      'fromEnvironment is restricted to AppConfig (and MCP_TOOLKIT in agent_toolkit.dart)',
      () {
        const allowedStringFromEnvFiles = <String>{
          'lib/core/config/app_config.dart',
        };
        const allowedBoolFromEnvFiles = <String>{
          'lib/core/config/app_config.dart',
          'lib/core/agent/agent_toolkit.dart',
        };

        final stringPattern = RegExp(r'\bString\.fromEnvironment\b');
        final boolPattern = RegExp(r'\bbool\.fromEnvironment\b');
        final intPattern = RegExp(r'\bint\.fromEnvironment\b');

        final violations = <String>[];
        for (final file in _dartFilesIn('${root.path}/lib')) {
          final relPath = _relativePath(root, file);
          final lines = file.readAsLinesSync();
          for (var i = 0; i < lines.length; i++) {
            final line = _stripLineComment(lines[i]);
            if (stringPattern.hasMatch(line) &&
                !allowedStringFromEnvFiles.contains(relPath)) {
              violations.add('$relPath:${i + 1} uses String.fromEnvironment');
            }
            if (boolPattern.hasMatch(line) &&
                !allowedBoolFromEnvFiles.contains(relPath)) {
              violations.add('$relPath:${i + 1} uses bool.fromEnvironment');
            }
            if (intPattern.hasMatch(line)) {
              violations.add('$relPath:${i + 1} uses int.fromEnvironment');
            }
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Read build configuration only via AppConfig.fromEnvironment() '
              'in lib/core/config/app_config.dart.',
        );
      },
    );

    test(
      'every ChangeNotifier uses SafeChangeNotifierMixin (except frozen legacy baseline)',
      () {
        const legacyChangeNotifiersWithoutMixin = <String>{
          'lib/core/security/auth_notifier.dart:AuthNotifier',
          'lib/pages/customers/customer_detail/controllers/customer_detail_controller.dart:CustomerDetailController',
          'lib/pages/customers/customer_register/controllers/customer_register_controller.dart:CustomerRegisterController',
          'lib/pages/setup/setup_controller.dart:SetupController',
          'lib/widgets/core/ws_drawer/ws_drawer_controller.dart:WsDrawerController',
        };

        final classHeaderPattern = RegExp(
          r'class\s+(\w+)\s+([^{]*)\{',
          multiLine: true,
        );
        final changeNotifierPattern = RegExp(
          r'\b(?:extends|with)\b[^;]*\bChangeNotifier\b',
        );
        final safeMixinPattern = RegExp(r'\bSafeChangeNotifierMixin\b');

        final violations = <String>[];
        for (final file in _dartFilesIn('${root.path}/lib')) {
          final relPath = _relativePath(root, file);
          final content = file.readAsStringSync();
          for (final match in classHeaderPattern.allMatches(content)) {
            final className = match.group(1)!;
            final clauses = match.group(2)!;
            if (!changeNotifierPattern.hasMatch(clauses)) continue;
            if (safeMixinPattern.hasMatch(clauses)) continue;

            final key = '$relPath:$className';
            if (!legacyChangeNotifiersWithoutMixin.contains(key)) {
              violations.add(key);
            }
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'New ChangeNotifier classes must mix in SafeChangeNotifierMixin.',
        );
      },
    );
  });

  group('UI feedback guardrails', () {
    test(
      'controllers, interceptors, services and core do not import SnackBarUtil',
      () {
        const snackBarImport =
            'package:flutter_workshop_front/utils/snackbar_util.dart';

        bool isNonUiLayer(String relPath) {
          if (relPath.startsWith('lib/core/') ||
              relPath.startsWith('lib/services/') ||
              relPath.startsWith('lib/repositories/')) {
            return true;
          }
          return relPath.startsWith('lib/pages/') &&
              (relPath.contains('/controller/') ||
                  relPath.contains('/controllers/'));
        }

        final violations = <String>[];
        for (final file in _dartFilesIn('${root.path}/lib')) {
          final relPath = _relativePath(root, file);
          if (!isNonUiLayer(relPath)) continue;
          if (_extractImports(
            file.readAsStringSync(),
          ).contains(snackBarImport)) {
            violations.add(relPath);
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Controllers and the HTTP layer publish a UiMessage '
              '(UiMessageSource / UiMessageBus); only pages and widgets show '
              'it, through UiMessageListener.',
        );
      },
    );

    test('only SnackBarUtil shows snackbars (no ScaffoldMessenger.of)', () {
      final violations = <String>[];
      for (final file in _dartFilesIn('${root.path}/lib')) {
        final relPath = _relativePath(root, file);
        if (relPath == 'lib/utils/snackbar_util.dart') continue;
        final source = file.readAsStringSync();
        if (source.contains('ScaffoldMessenger.of(') ||
            source.contains('.showSnackBar(')) {
          violations.add(relPath);
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Show feedback with SnackBarUtil (widgets) or UiMessage '
            '(controllers) so every message has the same look.',
      );
    });

    test('no class in lib/ extends InheritedWidget or InheritedNotifier', () {
      final inheritedPattern = RegExp(
        r'\bextends\s+(InheritedWidget|InheritedNotifier)\b',
      );
      final violations = <String>[];
      for (final file in _dartFilesIn('${root.path}/lib')) {
        final relPath = _relativePath(root, file);
        final source = file.readAsStringSync();
        if (inheritedPattern.hasMatch(source)) {
          violations.add(relPath);
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Use ChangeNotifierProvider instead of InheritedWidget/Notifier.',
      );
    });

    test('pubspec.yaml does not bundle .env as an asset', () {
      final pubspec = File('${root.path}/pubspec.yaml').readAsStringSync();
      final envAssetPattern = RegExp(
        r'''^\s*-\s*['"]?\.env(\.|$|['"\s])''',
        multiLine: true,
      );
      expect(
        envAssetPattern.hasMatch(pubspec),
        isFalse,
        reason:
            '.env must never be bundled as a Flutter asset; use --dart-define-from-file=.env.',
      );
    });

    test(
      'no file in lib/ imports legacy widgets/shared/refresh_on_return.dart',
      () {
        final violations = <String>[];
        for (final file in _dartFilesIn('${root.path}/lib')) {
          final relPath = _relativePath(root, file);
          final content = file.readAsStringSync();
          for (final importUri in _extractImports(content)) {
            if (importUri.contains('widgets/shared/refresh_on_return')) {
              violations.add('$relPath -> $importUri');
            }
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Use RefreshOnReturn<T> from lib/core/route/refresh_on_return.dart '
              'backed by wsRouteObserver instead of the legacy widget.',
        );
      },
    );

    test('Dio is only instantiated in core/di or approved factories', () {
      const allowedFiles = <String>{
        'lib/core/http/custom_dio.dart',
        'lib/services/update/update_service.dart',
      };
      final dioCtorPattern = RegExp(r'\bDio\s*\(');

      final violations = <String>[];
      for (final file in _dartFilesIn('${root.path}/lib')) {
        final relPath = _relativePath(root, file);
        if (relPath.startsWith('lib/core/di/') ||
            allowedFiles.contains(relPath)) {
          continue;
        }
        final source = _stripLineComments(file.readAsStringSync());
        if (dioCtorPattern.hasMatch(source)) {
          violations.add(relPath);
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Wire Dio only in AppDependencies.create (or CustomDio factory) '
            'and inject via constructor.',
      );
    });
  });

  group('Semantics guardrails', () {
    test(
      'form fields in lib/pages/ declare semanticsIdentifier (except frozen legacy baseline)',
      () {
        const formFieldWidgets = <String>[
          'CustomTextField',
          'CustomDateFormField',
          'CustomDropdownButtonFormField',
          'WsDropdownFormField',
          'SearchableDropdownFormField',
          'SwitchFormField',
          'NotificationTemplateField',
        ];

        // Frozen counts of legacy CustomTextField calls without semanticsIdentifier.
        const legacyMissingCounts = <String, int>{};

        final widgetPattern = RegExp(
          '\\b(${formFieldWidgets.join('|')})(?:<[^>]+>)?\\s*\\(',
        );

        final violations = <String>[];
        for (final file in _dartFilesIn('${root.path}/lib/pages')) {
          final relPath = _relativePath(root, file);
          final source = _stripLineComments(file.readAsStringSync());
          var missingInFile = 0;

          for (final match in widgetPattern.allMatches(source)) {
            final openParen = match.end - 1;
            final closeParen = _findMatchingParen(source, openParen);
            if (closeParen == -1) continue;
            final args = source.substring(openParen, closeParen + 1);
            if (!args.contains('semanticsIdentifier:')) {
              missingInFile++;
            }
          }

          final allowed = legacyMissingCounts[relPath] ?? 0;
          if (missingInFile > allowed) {
            violations.add(
              '$relPath: $missingInFile form field(s) missing semanticsIdentifier '
              '(allowed legacy baseline: $allowed)',
            );
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Every form field in lib/pages/ must pass semanticsIdentifier: '
              '\'<page>.<element>\' so E2E and widget tests target stable IDs.',
        );
      },
    );

    test(
      'Semantics identifiers in lib/pages/ follow <page>.<element> format',
      () {
        final idPattern = RegExp(
          r'''(?:semanticsIdentifier|\bidentifier)\s*:\s*['"]([^'"]+)['"]''',
        );

        final violations = <String>[];
        for (final file in _dartFilesIn('${root.path}/lib/pages')) {
          final relPath = _relativePath(root, file);
          final source = _stripLineComments(file.readAsStringSync());
          for (final match in idPattern.allMatches(source)) {
            final value = match.group(1)!;
            if (!value.contains('.') || RegExp(r'\s').hasMatch(value)) {
              violations.add('$relPath -> "$value"');
            }
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Semantics identifiers must use dot-separated <page>.<element> '
              'format with no whitespace.',
        );
      },
    );

    test(
      'static Semantics identifiers are not duplicated across different page sections',
      () {
        final idPattern = RegExp(
          r'''(?:semanticsIdentifier|\bidentifier)\s*:\s*['"]([^'"]+)['"]''',
        );

        final sectionsById = <String, Set<String>>{};
        for (final file in _dartFilesIn('${root.path}/lib/pages')) {
          final relPath = _relativePath(root, file);
          final parts = relPath.split('/');
          final section = parts.length >= 3 ? parts[2] : relPath;
          final source = _stripLineComments(file.readAsStringSync());
          for (final match in idPattern.allMatches(source)) {
            final value = match.group(1)!;
            if (value.contains(r'$')) continue;
            sectionsById.putIfAbsent(value, () => <String>{}).add(section);
          }
        }

        final violations = <String>[];
        for (final entry in sectionsById.entries) {
          if (entry.value.length > 1) {
            final sections = entry.value.toList()..sort();
            violations.add('${entry.key} -> ${sections.join(', ')}');
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Static Semantics identifiers must be unique across page sections '
              'because offstage pages remain in the widget tree.',
        );
      },
    );
  });

  group('Test hygiene guardrails', () {
    test('no test file imports another *_test.dart file', () {
      final violations = <String>[];
      for (final file in _dartFilesIn('${root.path}/test')) {
        final relPath = _relativePath(root, file);
        final content = file.readAsStringSync();
        for (final importUri in _extractImports(content)) {
          if (importUri == 'package:flutter_test/flutter_test.dart') continue;
          if (importUri.endsWith('_test.dart')) {
            violations.add('$relPath -> $importUri');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Shared test helpers belong in test/support/, never imported from '
            'another *_test.dart file.',
      );
    });

    test(
      'no test overrides FlutterError.onError to ignore overflowed errors',
      () {
        final onErrorPattern = RegExp(r'FlutterError\.onError\s*=');
        final overflowPattern = RegExp(
          'overflow'
          'ed',
          caseSensitive: false,
        );

        final violations = <String>[];
        for (final file in _dartFilesIn('${root.path}/test')) {
          final relPath = _relativePath(root, file);
          if (relPath == 'test/architecture/architecture_test.dart') continue;

          final content = file.readAsStringSync();
          if (onErrorPattern.hasMatch(content) &&
              overflowPattern.hasMatch(content)) {
            violations.add(relPath);
          }
        }

        expect(
          violations,
          isEmpty,
          reason:
              'Do not silence overflowed errors in FlutterError.onError; fix the '
              'widget layout or configure a realistic surfaceSize in '
              'widget_test_harness.dart.',
        );
      },
    );

    test(
      'every *_page.dart in lib/pages/ is covered by a visual scenario in test/visual/scenarios/',
      () {
        final scenarioFiles = _dartFilesIn(
          '${root.path}/test/visual/scenarios',
        );
        final allScenarioContent = scenarioFiles
            .map((f) => f.readAsStringSync())
            .join('\n');

        final missing = <String>[];
        for (final pageFile in _dartFilesIn('${root.path}/lib/pages')) {
          final relPath = _relativePath(root, pageFile);
          if (!relPath.endsWith('_page.dart')) continue;
          final packageImport = relPath.replaceFirst(
            'lib/',
            'package:flutter_workshop_front/',
          );
          if (!allScenarioContent.contains(packageImport)) {
            missing.add(relPath);
          }
        }

        expect(
          missing,
          isEmpty,
          reason:
              'Every *_page.dart must have at least one visual scenario in '
              'test/visual/scenarios/ so the visual capture catalog stays '
              'complete.',
        );
      },
    );
  });

  group('Color token ratchet', () {
    test('diretórios migrados não usam Color(0x...) nem Colors.*', () {
      final violations = <String>[];
      for (final relativeDir in _migratedDirectories) {
        expect(
          relativeDir == 'lib/core/design' ||
              relativeDir.startsWith('lib/core/design/'),
          isFalse,
          reason: 'lib/core/design/ é isento do ratchet de cores.',
        );
        // Aceita diretório ou arquivo avulso (`*.dart`) já migrado.
        final singleFile = File('${root.path}/$relativeDir');
        final isFile = FileSystemEntity.isFileSync(singleFile.path);
        final dir = Directory('${root.path}/$relativeDir');
        expect(
          isFile ? singleFile.existsSync() : dir.existsSync(),
          isTrue,
          reason: 'Diretório migrado não encontrado: $relativeDir',
        );
        final files = isFile ? [singleFile] : _dartFilesIn(dir.path);
        for (final file in files) {
          final relPath = _relativePath(root, file);
          if (relPath.startsWith('lib/core/design/')) continue;
          final source = file.readAsStringSync();
          for (final violation in _detectHardcodedColors(source)) {
            violations.add('$relPath $violation');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Cores hardcoded encontradas em diretórios já migrados. Use '
            'WsColors/WsStatusColors (ou adicione o diretório à lista apenas '
            'quando ele estiver limpo):\n${violations.join('\n')}',
      );
    });

    test('detector acusa Color(0x...) e Colors.* (exceto transparent)', () {
      expect(
        _detectHardcodedColors('final color = Color(0xFF000000);'),
        isNotEmpty,
      );
      expect(_detectHardcodedColors('final color = Colors.red;'), isNotEmpty);
      expect(
        _detectHardcodedColors('final color = Colors.transparent;'),
        isEmpty,
      );
      expect(
        _detectHardcodedColors(
          '// Color(0xFF000000)\nfinal color = Colors.transparent;',
        ),
        isEmpty,
      );
    });
  });
}

final _colorHexLiteralPattern = RegExp(r'\bColor\s*\(\s*0[xX]');
final _colorsPrefixPattern = RegExp(r'\bColors\s*\.(?!\s*transparent\b)');

List<String> _detectHardcodedColors(String source) {
  final violations = <String>[];
  final withoutBlockComments = source.replaceAll(
    RegExp(r'/\*.*?\*/', dotAll: true),
    '',
  );
  final lines = withoutBlockComments.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = _stripLineComment(lines[i]);
    if (_colorHexLiteralPattern.hasMatch(line)) {
      violations.add('${i + 1}: Color(0x...) hardcoded (${line.trim()})');
    }
    if (_colorsPrefixPattern.hasMatch(line)) {
      violations.add('${i + 1}: Colors.* hardcoded (${line.trim()})');
    }
  }
  return violations;
}

List<File> _dartFilesIn(String dirPath) {
  final dir = Directory(dirPath);
  if (!dir.existsSync()) return const [];
  final files =
      dir
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return files;
}

String _relativePath(Directory root, File file) {
  final rootPath = root.path.replaceAll('\\', '/');
  final filePath = file.path.replaceAll('\\', '/');
  if (filePath.startsWith('$rootPath/')) {
    return filePath.substring(rootPath.length + 1);
  }
  return filePath;
}

Iterable<String> _extractImports(String content) {
  final importPattern = RegExp(
    r'''^\s*import\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );
  return importPattern.allMatches(content).map((m) => m.group(1)!);
}

String _stripLineComment(String line) {
  final index = line.indexOf('//');
  return index == -1 ? line : line.substring(0, index);
}

String _stripLineComments(String source) {
  return source.split('\n').map(_stripLineComment).join('\n');
}

int _findMatchingParen(String source, int openIndex) {
  var depth = 0;
  for (var i = openIndex; i < source.length; i++) {
    final ch = source[i];
    if (ch == '(') {
      depth++;
    } else if (ch == ')') {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}
