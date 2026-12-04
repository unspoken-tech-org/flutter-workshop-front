# Agent Guide for flutter-workshop-front

Only what the code does not tell you.

## Environment

- `.env` is never committed or bundled as an asset: configure via `bash scripts/set_env.sh local` or `bash scripts/set_env.sh prd` (or copy `.env.example`) and run with `--dart-define-from-file=.env`.

## Security & Auth

- `SecurityInterceptor` and `AuthService` own token injection, refresh, and logout; controllers never handle token renewal.
- Only force logout on `403` when the API rejects the credential (`auth.invalid.api.key` or `auth.invalid.token`); generic `403` responses (role/WAF) propagate to the caller.
- Never convert transient network/refresh failures into `DioExceptionType.cancel` (`GlobalErrorInterceptor` silences `cancel`); return/propagate them so errors surface and the session stays intact.
- Offline or storage failures at boot preserve `apiKey` and route via `AuthRouteState.offline` / `AuthRouteState.storageError` (`BootstrapErrorPage`), never to `needsSetup`.

## HTTP & Logging

- Services call the API through `ApiClient.send` (`lib/core/http/api_client.dart`) with the endpoint's `expectedStatus` and return `Result<T>` (`lib/core/result/`); never check status codes in services. Controllers handle `Ok`/`Err` with an exhaustive `switch` on `AppFailure`. Exceptions: `AuthService` and `UpdateService`.
- `AppLogger` messages record events and codes, never request/response payloads, tokens or customer data; `LogSanitizer` is a safety net, not the filter.

## Configuration & Dependencies

- Build config is read only by `AppConfig.fromEnvironment()` (`lib/core/config/app_config.dart`), validated at boot; an invalid config shows `ConfigErrorApp` instead of crashing later. Never call `String.fromEnvironment` elsewhere.
- `AppDependencies.create` (`lib/core/di/app_dependencies.dart`) is the only place that builds services, repositories, `Dio` and storage. Repositories (`DeviceRepository`, `CustomerRepository`, `CatalogRepository`) are provided via `MultiProvider` and controllers depend on repositories (never `services/` directly, except `AuthService` and `UpdateService`); controllers and services receive dependencies through the constructor, with no defaults and no statics.
- Tests reuse `test/support/` (`MemorySecurityStorage`, `InMemorySecureKeyValueStore`, `StubHttpClientAdapter`, `widget_test_harness.dart`, `device_customer_fixture.dart`, `offlineApiClient`) instead of copying fakes; follow `CONVENTIONS.md`.

## State, UI & Domain

- Always use `ChangeNotifierProvider` (never `InheritedWidget`/`InheritedNotifier`, despite the legacy `InheritedAllCustomerController`) and `try-finally` around loading flags; canonical reference: `DeviceDetailsPage`.
- Prefer widget classes over `_build*` helper methods.
- Represent monetary values with `Money(int cents)` (`lib/core/money/money.dart`), never raw `double` arithmetic.
- New paginated lists should use `InfiniteScrollListener` with `loadMoreFailed` guard and `LoadMoreErrorFooter`. on top of `PagedListController` (`lib/core/state/paged_list_controller.dart`), which owns items/paging and discards stale responses by generation. To update data already on screen call `refresh()` (keeps items, no shimmer, no-op while a `reload()` runs); use `reload()`/`updateQuery()` for a new query. Never recreate the controller or reset its state to refresh.
- A screen whose data depends on something editable in another screen (configuration, templates, catalog, the entity itself) mixes in `RefreshOnReturn<T>` (`lib/core/route/refresh_on_return.dart`) and implements `refreshOnReturn()` with the same load as `initState` (via `refresh()`, keeping content and user input). It subscribes to the single `wsRouteObserver` (`lib/core/route/ws_route_observer.dart`, registered in the `GoRouter`), which skips returns from dialogs/bottom sheets. Don't use the older `RefreshOnReturn` widget in `lib/widgets/shared/` for new screens.
- Colors only through `WsColors` and the `Ws*` design tokens (`lib/core/design/`); never `Color(...)` or `Colors.*` literals in pages/widgets.
- Every interactive control carries `Semantics(identifier: '<page>.<element>')` (form fields take `semanticsIdentifier:`); a test or agent that finds one missing adds it in the code instead of matching a label, since pages share labels and offstage pages stay in the tree. Conventions: skill `flutter-ui-mcp`. To drive the web app through those identifiers in a DOM tool (Maestro, `agent-browser`), start it with `--dart-define=WEB_SEMANTICS=true`; the normal debug boot leaves semantics off because forcing it on Flutter Web drops focus from text fields when a suggestion overlay opens.
- `Semantics` identifiers are a contract with `e2e-maestro` flows: renaming or removing one requires recording it under "E2E impactado" in the PR and in the Module's E2E task; never edit the flows in the same PR (prefer keeping existing identifiers).
- Every dropdown, menu or chip option is an interactive control too, so it carries its own `Semantics(identifier: '<page>.<element>.<valueKey>')`, keyed by the value's stable key (`dbName`, `name` or id) — never a formatted display label, since labels repeat across pages and offstage options stay in the tree. Widgets that render option lists (e.g. `WsDropdownFormField`, `SearchableDropdownFormField`) guarantee that by construction instead of leaving it to each call site; the string-only `CustomDropdownButtonFormField` keeps keying by the value string itself until the screen migrates to `WsDropdownFormField`.
- Web E2E testability (Maestro):
  - Disable route transition animations when `AppConfig.enableWebSemantics` is active (debug only) so clicks on fields immediately after navigation never lose focus mid-transition.
  - Keep primary entry screens deep-linkable via hash routes (e.g. `/home`, `/service-orders/:id`, `/service-orders/new`, `/customers/:id`) so E2E flows avoid redundant drawer/search hops.
  - Expose stable `Semantics(identifier: ...)` on list cards (`<page>.card.<id>`) and key loaded-state/read anchors (not only buttons/inputs) so flows synchronize on positive IDs instead of merged card text.
- A UI scenario that will be re-run goes to `integration_test/`, not to an MCP session (skill `flutter-ui-mcp`).

## Checks & Dependencies

- Run `flutter pub get` first (fresh worktree or changed `pubspec`), then `dart format .`, `flutter analyze`, and `flutter test` before handing off changes; CI fails on any of them. `flutter test` also runs `test/architecture/architecture_test.dart`, which enforces layer/DI/test-hygiene rules and frozen baselines from `CONVENTIONS.md`.
- Don't introduce new dependencies without a strong reason, and don't swallow exceptions silently unless documented (see `AuthService.logout`).

## Git

Never push to `main` or `release/*` directly, never squash or rebase a shared branch, and never create a tag unless the user asks: a tag publishes a release that every installed app downloads.

Read the matching file before the task (load it only then):

| Before you... | Read |
| --- | --- |
| write/edit tests or new layers | `CONVENTIONS.md` |
| run E2E UI validation | `../e2e-maestro/AGENTS.md` (`run-suite.sh smoke` or impact groups) |
| create a branch, open/merge a PR or deploy | `../workshop-coord/GIT_AND_DEPLOY.md` |
| commit | `instructions/git/commits.md` |
| create a tag or release (front specifics) | `instructions/git/releases.md` |
