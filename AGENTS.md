# AGENTS.md — Frontend (`flutter-workshop-front`)

Only what the code, `CONVENTIONS.md`, and `architecture_test.dart` do not tell you.

## Essential Commands

- Setup env (`.env` is never committed/bundled): `bash scripts/set_env.sh local` (or `prd`), run with `--dart-define-from-file=.env`
- Web E2E run: `--dart-define=WEB_SEMANTICS=true` (disables route animations in `!kReleaseMode`; in Web E2E `--profile`, `AppConfig` also reads `window.__E2E_CONFIG__` under `!kReleaseMode`, always ignored in `kReleaseMode`)
- Visual capture (on-demand full-page PNGs; `--viewport-only` for fixed height): `./scripts/capture-screen.sh <scenario|glob|all> --viewports desktop,mobile,360 --out <dir>` (`--list` shows scenarios in `test/visual/scenarios/`; skipped by default `flutter test`)
- Before handoff (single command: auto-runs `flutter pub get` when needed, formats with `--fix`, runs `flutter analyze` and focused tests + `architecture_test.dart`; never run `dart format` manually before `pub get`; pass `--all` for full suite): `bash scripts/check-local.sh --fix [test_files...]`
- Dead code check (isolated `dart_code_linter` cache; run after refactors, before standalone PRs to `main`, and at Module end): `bash scripts/check-dead-code.sh` (see [CONVENTIONS.md](CONVENTIONS.md))

## Critical Rules

- **Auth & error traps:** Force logout on `403` only for `auth.invalid.api.key` / `auth.invalid.token` (propagate generic `403`). Never convert transient network/refresh failures into `DioExceptionType.cancel` (`GlobalErrorInterceptor` silences it). Offline/storage boot failures keep `apiKey` and route to `BootstrapErrorPage`, never `needsSetup`.
- **Logging:** `AppLogger` logs events/codes only—never payloads, tokens, or customer data.
- **Semantics & E2E contract:** Every interactive control, dropdown/menu/chip option, and list card (`<page>.card.<id>`) must carry `Semantics(identifier: '<page>.<element>')` (or `semanticsIdentifier:`). Renaming/removing an identifier requires listing it under `## Impacted E2E` in the PR via `bash scripts/patrol/impacted.sh --base origin/<base>` (never manual `grep` in `patrol_test/`, never edit `workshop-e2e-stack` in the same PR).
- **Git & Human Gates:** Follow [workshop-coord/GIT_AND_DEPLOY.md](../workshop-coord/GIT_AND_DEPLOY.md) (tags publish an app release).

## Read On Demand

| Before you... | Read |
| :--- | :--- |
| write/edit pages, controllers, services, DI, tokens, or tests | [CONVENTIONS.md](CONVENTIONS.md) |
| author or update Patrol E2E tests | [patrol_test/AGENTS.md](patrol_test/AGENTS.md) |
| run E2E UI validation | [workshop-e2e-stack/AGENTS.md](../workshop-e2e-stack/AGENTS.md) |
| create a branch, open/merge a PR, or deploy | [workshop-coord/GIT_AND_DEPLOY.md](../workshop-coord/GIT_AND_DEPLOY.md) |
| commit | [workshop-coord/templates/commits.md](../workshop-coord/templates/commits.md) |
| create a front tag or release | [instructions/git/releases.md](instructions/git/releases.md) |
