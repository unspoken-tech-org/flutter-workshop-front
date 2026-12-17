import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';

/// Armazenamento chave-valor seguro, abstraído para testes.
///
/// Produção usa [FlutterSecureKeyValueStore]; os testes usam o
/// `InMemorySecureKeyValueStore` de `test/support/`.
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  const FlutterSecureKeyValueStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    wOptions: WindowsOptions(),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}

/// Armazenamento em memória do processo, compartilhado entre instâncias.
///
/// Selecionado por `--dart-define=SECURE_STORAGE=memory`: o E2E Linux chama
/// `main()` de novo no mesmo processo e precisa que os dados sobrevivam à
/// recriação do store/grafo sem tocar no keyring do desenvolvedor.
class MemorySecureKeyValueStore implements SecureKeyValueStore {
  const MemorySecureKeyValueStore();

  static final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    _values.clear();
  }

  @visibleForTesting
  static void clearForTesting() => _values.clear();
}

/// Store escolhido no boot conforme `AppConfig.useMemorySecureStorage`.
SecureKeyValueStore createSecureKeyValueStore(AppConfig config) =>
    config.useMemorySecureStorage
    ? const MemorySecureKeyValueStore()
    : const FlutterSecureKeyValueStore();
