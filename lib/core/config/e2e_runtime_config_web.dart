import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Lê `window.__E2E_CONFIG__` e devolve só os valores primitivos.
///
/// O objeto é injetado pelo harness E2E antes do app subir, permitindo trocar
/// `baseUrl`/`devApiKey` sem rebuildar a Web. Qualquer falha (objeto ausente,
/// valor exótico, acesso bloqueado) devolve mapa vazio: o boot cai de volta nos
/// `--dart-define`.
Map<String, Object?> readE2eRuntimeConfig() {
  try {
    final decoded = globalContext
        .getProperty<JSAny?>('__E2E_CONFIG__'.toJS)
        .dartify();
    if (decoded is! Map<Object?, Object?>) {
      return const <String, Object?>{};
    }

    final values = <String, Object?>{};
    decoded.forEach((key, value) {
      if (key is String && _isPrimitive(value)) {
        values[key] = value;
      }
    });
    return values;
  } catch (_) {
    return const <String, Object?>{};
  }
}

bool _isPrimitive(Object? value) =>
    value is String || value is bool || value is num;
