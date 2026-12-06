import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/security/secure_key_value_store.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';

/// Presets de tamanho da fonte oferecidos em Configurações.
///
/// [key] é a chave estável persistida no storage e usada no identificador de
/// semântica (`settings.fontScale.option.<key>`), nunca o texto exibido.
enum WsFontScale {
  compact(key: 'compact', label: 'Compacto', percentLabel: '90%', scale: 0.90),
  standard(key: 'standard', label: 'Padrão', percentLabel: '100%', scale: 1.00),
  large(key: 'large', label: 'Grande', percentLabel: '112%', scale: 1.12),
  extraLarge(
    key: 'extra_large',
    label: 'Extra grande',
    percentLabel: '125%',
    scale: 1.25,
  );

  const WsFontScale({
    required this.key,
    required this.label,
    required this.percentLabel,
    required this.scale,
  });

  /// Chave estável persistida em `ui_font_scale`.
  final String key;

  /// Rótulo exibido ao usuário.
  final String label;

  /// Percentual exibido ao lado do rótulo (`90%`, `100%`, ...).
  final String percentLabel;

  /// Fator aplicado em `MediaQuery.textScaler` (`TextScaler.linear`).
  final double scale;

  /// Valor salvo [key] ou [standard] quando ele é ausente/desconhecido.
  static WsFontScale fromKey(String? key) {
    for (final preset in values) {
      if (preset.key == key) return preset;
    }
    return standard;
  }
}

/// Tamanho da fonte escolhido neste dispositivo, aplicado globalmente pelo
/// `MediaQuery.textScaler` do `MaterialApp` (ver `lib/main.dart`).
///
/// A preferência vive fora de [SecurityStorage]: logout e reset de
/// provisionamento não apagam o tamanho escolhido.
class FontScaleController extends ChangeNotifier with SafeChangeNotifierMixin {
  FontScaleController(this._store);

  /// Chave dedicada no [SecureKeyValueStore], fora do namespace de credenciais.
  static const String storageKey = 'ui_font_scale';

  final SecureKeyValueStore _store;

  WsFontScale _current = WsFontScale.standard;

  /// Incrementado a cada seleção do usuário: um `load()` que termina depois
  /// de um `setPreset()` não sobrescreve a escolha mais recente.
  int _selectionRevision = 0;

  /// Serializa as escritas para que a última intenção seja a gravada, mesmo
  /// quando duas chamadas de `setPreset()` se sobrepõem.
  Future<void> _writeTail = Future<void>.value();
  int _writeGeneration = 0;

  WsFontScale get current => _current;

  double get scale => _current.scale;

  bool get isDefault => _current == WsFontScale.standard;

  /// Lê a preferência salva. Nunca lança: storage ausente, valor desconhecido
  /// ou exceção de leitura mantêm [WsFontScale.standard].
  Future<void> load() async {
    final revisionAtStart = _selectionRevision;
    final String? raw;
    try {
      raw = await _store.read(storageKey);
    } catch (error, stackTrace) {
      AppLogger.warning(
        'FontScale',
        'Failed to read font scale preference',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    // O usuário escolheu enquanto a leitura estava em voo: a escolha vence.
    if (revisionAtStart != _selectionRevision) return;

    final restored = WsFontScale.fromKey(raw);
    if (restored == _current) return;
    _current = restored;
    notifyListeners();
  }

  /// Aplica o preset imediatamente em memória e agenda a gravação.
  ///
  /// Erro de storage é apenas logado: a seleção em memória (já aplicada na
  /// UI) permanece válida e o app não trava.
  Future<void> setPreset(WsFontScale preset) {
    _selectionRevision++;
    final changed = _current != preset;
    _current = preset;
    if (changed) notifyListeners();
    return _persist(preset);
  }

  /// Volta ao [WsFontScale.standard] (100%).
  Future<void> resetToDefault() => setPreset(WsFontScale.standard);

  Future<void> _persist(WsFontScale preset) {
    final generation = ++_writeGeneration;
    final write = _writeTail.then((_) async {
      // Uma seleção mais nova já substituiu esta: a última intenção vence.
      if (generation != _writeGeneration) return;
      try {
        await _store.write(storageKey, preset.key);
      } catch (error, stackTrace) {
        AppLogger.warning(
          'FontScale',
          'Failed to persist font scale preference',
          error: error,
          stackTrace: stackTrace,
        );
      }
    });
    _writeTail = write;
    return write;
  }
}
