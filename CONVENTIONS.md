# Convenções de Arquitetura e Testes — flutter-workshop-front

Este documento registra as convenções obrigatórias para código novo e revisões de PR em `flutter-workshop-front/`. Regras executáveis estão travadas em [test/architecture/architecture_test.dart](test/architecture/architecture_test.dart) e rodam automaticamente no `flutter test`.

---

## 1. Convenções de Arquitetura

1. **Fronteira `lib/pages/` -> repositórios:** páginas e controllers em `lib/pages/` dependem de repositórios (`DeviceRepository`, `CustomerRepository`, `CatalogRepository`), nunca de `services/` ou `package:dio/` diretamente.
   - **Exceções permitidas (`AGENTS.md`):** `AuthService` e `UpdateService` (hoje em `bootstrap_error_page.dart`, `setup_controller.dart`, `setup_page.dart` e `home_page.dart`).
   - **Por quê:** manter desacoplamento de transporte HTTP e tratamento uniforme de `Result<T>` / `AppFailure`.
2. **Configuração de build e runtime E2E centralizada:** `String.fromEnvironment` e a leitura de `window.__E2E_CONFIG__` (`readE2eRuntimeConfig()`, usada pelo harness E2E em Web `--profile` apenas sob `!kReleaseMode` e sempre ignorada em `kReleaseMode`) só podem viver em `lib/core/config/` (`AppConfig.fromEnvironment()`). `bool.fromEnvironment('MCP_TOOLKIT')` em `lib/core/agent/agent_toolkit.dart` é a única exceção de flag de tooling.
   - **Por quê:** validação única no boot com fallback para `ConfigErrorApp`.
3. **`SafeChangeNotifierMixin` obrigatório:** todo novo `ChangeNotifier` em `lib/` deve usar `with SafeChangeNotifierMixin` (referência: `HomeDashboardController`, `ServiceOrderDetailsController`, `NewServiceOrderController`).
   - **Baseline congelada (legado):** `AuthNotifier`, `CustomerDetailController`, `CustomerRegisterController`, `SetupController` e `WsDrawerController` estão congelados na baseline de `architecture_test.dart` até sua migração.
4. **Feedback ao usuário só na UI:** controllers, interceptors, `core/`, `services/` e `repositories/` nunca importam `SnackBarUtil`. O controller publica `UiSuccess`/`UiError` (`with UiMessageSource`, `emitSuccess`/`emitError`), o interceptor HTTP chama o `onMessage` recebido (`UiMessageBus` do `AppDependencies`) e a página exibe com `UiMessageListener`/`ProviderUiMessageListener`.
   - **Falha de `Result`:** use `emitFailure(failure, 'fallback')`, não `emitError` direto. Sem rede, o `GlobalErrorInterceptor` já mostrou o toast global e a falha chega com `shownGlobally`; `emitFailure` não repete a mensagem.
5. **Ação assíncrona de tela = `Command`:** cada ação (carregar, salvar, criar) é um `Command<A, T>` (`lib/core/ui/command.dart`) com `running` e `result`/`error` próprios; o controller encaminha `addListener(notifyListeners)`, em vez de guardas e flags manuais.
   - **Leituras recarregáveis de lista/busca usam `LatestCommand` (vence a chamada mais recente); salvar e criar permanecem em `Command`.**
   - **Shimmer só no carregamento:** a página troca o conteúdo pelo shimmer apenas com o `Command` de carregamento (`isFetching`/`isLoading`), nunca com o de salvar ou criar. Durante o salvamento o formulário fica na tela (com o que foi digitado), o botão de ação mostra progresso e ele e o Cancelar ficam desabilitados. Referências: `EditActionButtons` (cliente) e `DeviceCustomerSaveButton` (aparelho).
6. **Validação e formatação BR centralizadas:** validadores de `FormField` em `lib/core/validators/form_validators.dart` (textos de erro únicos) e data, telefone, CPF e `digitsOnly` em `lib/core/format/br_format.dart`; proibido novo `DateFormat('dd/MM/yyyy')` ou `RegExp(r'\D')` fora deles.
7. **Semântica de controles e de opções (`Semantics.identifier`):** todo controle interativo expõe `Semantics(identifier: '<page>.<element>')` (campos de formulário recebem `semanticsIdentifier:`) e **cada opção** de dropdown/menu/chip expõe o seu próprio `Semantics(identifier: '<page>.<element>.<chave>')`, com a chave estável do valor (`dbName`, `name` ou id) — nunca um rótulo formatado. Widgets que renderizam listas de opções (`WsDropdownFormField`, `SearchableDropdownFormField`) entregam os dois identificadores por construção; o call site não repete `Semantics` opção a opção. `CustomDropdownButtonFormField` é string-only: usa o próprio valor string como chave enquanto a tela não migrar para `WsDropdownFormField`.

   ```dart
   Semantics(
     identifier: 'serviceOrder.status', // campo: <page>.<element>
     child: WsDropdownFormField<StatusEnum>(...),
   );

   // cada opção: <page>.<element>.<chave estável do valor>
   Semantics(
     identifier: 'serviceOrder.status.${status.dbName}', // 'EM_ANDAMENTO', não 'Em andamento'
     child: Text(status.displayName),
   );
   ```

   - **Por quê:** é o contrato dos widget tests (`find.bySemanticsIdentifier`) e dos testes E2E Patrol (`patrol_test/`). Páginas compartilham labels (ex.: `Salvar`, `Sexo`) e páginas offstage continuam na árvore, então casar por texto acerta o alvo errado — ou dois; a opção sofre do mesmo problema, com o agravante de existir também na cópia pré-selecionada do botão. Usar a chave do valor mantém o id válido quando o texto exibido muda (sinônimo, revisão de copy) e é o mesmo valor que o E2E precisa afirmar. Cards de lista usam `<page>.card.<id>`, e rotas primárias devem permanecer deep-linkable.
8. **Auth & tratamento de erros:** `SecurityInterceptor` e `AuthService` controlam injeção de token, refresh e logout. Forçar logout em `403` apenas para `auth.invalid.api.key` / `auth.invalid.token`; propagar `403` genérico (role/WAF). Nunca converter falhas transitórias de rede/refresh em `DioExceptionType.cancel` (`GlobalErrorInterceptor` silencia). Falhas offline/storage no boot preservam `apiKey` e redirecionam para `AuthRouteState.offline` / `storageError` (`BootstrapErrorPage`), nunca `needsSetup`.
9. **HTTP, DI, domínio & logging:**
   - Services usam `ApiClient.send` (`expectedStatus`) e retornam `Result<T>` (exceto `AuthService`/`UpdateService`); controllers fazem `switch` exaustivo em `AppFailure`.
   - `AppLogger` registra apenas eventos/códigos — nunca payloads, tokens ou dados de clientes.
   - Conectar services/repositories/`Dio`/storage somente em `AppDependencies.create` e injetar via construtor (sem defaults/statics).
   - Usar `Money(int cents)` para valores monetários (nunca `double` puro); envolver flags de loading em `try-finally` (`DeviceDetailsPage` é referência); preferir classes de widget a métodos `_build*`.
10. **Listas, navegação & design tokens:**
    - Listas paginadas usam `InfiniteScrollListener` (`loadMoreFailed` + `LoadMoreErrorFooter`); usar `refresh()` para atualização in-place e `reload()`/`updateQuery()` para novas buscas (nunca recriar controllers).
    - Telas que dependem de dados editados em outra tela usam o mixin `RefreshOnReturn<T>` (`lib/core/route/refresh_on_return.dart`, com `wsRouteObserver`).
    - Em código novo, usar apenas `WsColors` e tokens `Ws*` (`lib/core/design/`), evitando `Color(...)` ou `Colors.*` diretos em pages/widgets.
    - Evitar novas dependências e `catch` silenciosos não documentados; testes E2E re-executáveis vão em `patrol_test/`.
11. **Barra de navegação do Android (recuo inferior no celular):** o Android desenha a barra por cima do app, e nada que o usuário lê ou toca pode ficar embaixo dela.
    - **Telas com `WsScaffold`:** o scaffold já termina o conteúdo acima da barra; não adicionar outro recuo.
    - **Tela interna com rodapé fixo próprio:** passar `hasMobileFooter: true` e envolver o conteúdo do rodapé em `SafeArea(top: false)`, para o fundo chegar ao fim da tela. Se o rodapé some em algum estado (ex.: OS encerrada), a rolagem aplica o recuo nesse estado (referência: `MobileOrderDetailsBody`).
    - **`Scaffold` direto e bottom sheets:** aplicar `SafeArea` por conta própria.
    - **Teste:** `simulateAndroidNavigationBar(tester)` (`test/support/widget_test_harness.dart`). O viewport padrão dos testes e das capturas visuais não tem a barra, então o erro não aparece sem ele.
12. **Invariantes de estado assíncrono e UI:**
    - **Todo estado assíncrono fecha:** duplo clique, tela fechada no meio da chamada ou resposta antiga chegando atrasada nunca deixam loader travado e sempre refletem a última intenção.
    - **Side effects não descartam dados do usuário:** `refresh()`, navegação de retorno ou erros nunca limpam formulários, rascunhos ou seleções em edição.
    - **Falhas preservam o último estado válido:** erros transitórios mostram feedback (`UiMessage` / `SnackBarUtil`) sem apagar dados já carregados na tela.

---

## 2. Convenções Obrigatórias de Testes

1. **Espelhamento 1:1 e zero arquivos soltos:** todo arquivo `*_test.dart` em `test/` espelha o caminho do alvo em `lib/` (exceto `test/architecture/` e `test/visual/`). Proibido `*_test.dart` na raiz de `test/` ou em pastas paralelas fora de `lib/` (como `test/auth/`, `test/setup/`, `test/integration/`).
2. **Proibido importar outro `*_test.dart`:** código compartilhado (adapters HTTP, fakes, fixtures, helpers de pump) vive exclusivamente em `test/support/`.
3. **HTTP via `StubHttpClientAdapter` e fakes explícitos (sem `noSuchMethod` silencioso):** para testar camadas sobre `Dio`, usar `Dio` real com `StubHttpClientAdapter` (`test/support/http/stub_http_client_adapter.dart`) — nunca `class MockDio implements Dio` com `noSuchMethod`. Fakes de repositório/serviço estendem `Fake` do `flutter_test` (falhando rápido em métodos inesperados) e retornam `Ok(...)` / `Err(AppFailure)` diretamente — proibido usar `result_guard.dart` em testes novos.
4. **Fixtures tipadas:** construir modelos de domínio via `test/support/fixtures/` (ex.: `device_customer_fixture.dart`) com parâmetros nomeados e defaults sensatos — nunca copiar blocos `fromJson({...})` de 20+ linhas em novos testes.
5. **Sem vazamento de estado global:** toda mutação de `tester.view.physicalSize`, `tester.view.devicePixelRatio`, `FlutterError.onError`, `AppLogger` (`minLevel`, `mirrorToConsole`, sink) ou `MethodChannel` **deve** ser restaurada em `addTearDown` / `tearDown` / `tearDownAll` (preferencialmente via `test/support/widget_test_harness.dart`).
6. **Proibido silenciar `overflowed` em `FlutterError.onError`:** se um widget dá overflow no teste, ajustar o `surfaceSize` realista no harness (ex.: `1920x1080` para desktop) ou corrigir o layout do widget.
7. **Sem `Future.delayed` / `runAsync` arbitrário:** proibido esperar tempo de relógio real (`Future.delayed(250ms/500ms)`) em novos testes unitários ou de widget — usar `Completer`, `tester.pump(duration)` ou clock/debouncer injetável.
8. **Finders estáveis em widget tests:** para interagir com botões, campos e controles em testes novos ou tocados, preferir `find.bySemanticsIdentifier('<page>.<element>')` (com `tester.ensureSemantics()` via harness) em vez de `find.byType(...)` genérico; reservar `find.text(...)` para validar mensagens/conteúdo visível ao usuário.
9. **Toda asserção é explícita:** proibido teste "smoke" que apenas chama um método sem `expect(...)` verificando o efeito observável (retorno, estado do storage, payload enviado ou transição de estado).
10. **Testes por comportamento, não por PR:** nomear arquivos pelo sujeito testado (`<controller_ou_widget>_test.dart`) e organizar cenários em `group(...)` por operação/fluxo — evitar nomes de bug/PR soltos.
11. **Catálogo visual atualizado (`test/visual/`):** ao criar uma nova `*_page.dart` (verificado por `architecture_test.dart`) ou modal/estado visual relevante, registrar o cenário em `test/visual/scenarios/` e reutilizar/estender fixtures em `test/visual/visual_fixtures.dart` (ver `./scripts/capture-screen.sh --list`).

---

## 3. O Que Não Copiar (Legado)

- **Não copiar** `InheritedAllCustomerController` (`InheritedWidget`/`InheritedNotifier`) — usar `ChangeNotifierProvider` + `SafeChangeNotifierMixin`.
- **Não copiar** `MethodChannel('dev.fluttercommunity.plus/package_info')` em testes de `AuthService` — injetar `appVersion` pelo construtor.
- **Não copiar** `result_guard.dart` em novos testes ou fakes — retornar `Ok(...)` / `Err(AppFailure)` diretamente.

---

## 4. Limpeza de Código Morto (`dart_code_linter`)

- **Comando:** `bash scripts/check-dead-code.sh`
  - Instala e executa `dart_code_linter` (pinado em `4.4.5`, override via `DCL_VERSION`) em um `PUB_CACHE` isolado (`${XDG_CACHE_HOME:-$HOME/.cache}/dcl-pub`), sem alterar `pubspec.yaml` nem `pubspec.lock`.
  - Roda 4 verificações com `--monorepo` e `--exclude="{**/*.g.dart,**/*.freezed.dart,**/*.mocks.dart}"`:
    1. `check-unused-files lib` — detecta arquivos em `lib/` que não são mais alcançados pelo app vivo, **inclusive widgets/helpers usados apenas em testes ou no catálogo visual**.
    2. `check-unused-files lib test integration_test` — detecta helpers, fixtures e arquivos órfãos de teste.
    3. `check-unused-code --analyze-private-members lib`
    4. `check-unused-code --analyze-private-members lib test integration_test`
- **Quando rodar no fluxo do dia a dia:**
  - Ao concluir refactors ou substituições de telas/widgets (para remover código antigo e testes órfãos no mesmo PR).
  - Antes de abrir PR standalone para `main`.
  - Na validação final de um **Module**, antes do PR final de `feature/<module-slug>` para `main`.
- **Guardrails:**
  - **Nunca** usar `--delete-files` (avaliar manualmente cada remoção e seus testes/cenários visuais) nem `--analyze-public-members` (gera falsos positivos em APIs/models/enums).
  - Ao remover um arquivo ou símbolo morto, rodar o script novamente — remoções frequentemente destravam código morto em cascata.
