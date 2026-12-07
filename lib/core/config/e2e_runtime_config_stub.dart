/// Leitor de `window.__E2E_CONFIG__` em plataformas sem DOM.
///
/// Desktop, mobile e testes na VM não têm `window`: o runtime config do E2E é
/// sempre vazio e o boot usa apenas os `--dart-define`.
Map<String, Object?> readE2eRuntimeConfig() => const <String, Object?>{};
