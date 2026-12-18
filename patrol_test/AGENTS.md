# AGENTS.md — Patrol E2E Tests (`flutter-workshop-front/patrol_test`)

Authoring and validation rules for Patrol E2E tests in `patrol_test/`.

## Essential Commands

- Static E2E checks (IDs, text selectors, impacted script): `bash scripts/patrol/check-ids.sh && bash scripts/patrol/test-check-ids.sh && bash scripts/patrol/test-impacted.sh`
- Format & analyze tests: `dart format --output=none --set-exit-if-changed patrol_test && flutter analyze patrol_test`
- Impacted groups vs. base branch: `bash scripts/patrol/impacted.sh --base origin/<base>`
- Run Linux Patrol (single/impacted groups or parallel full suite): `E2E_DIR=../workshop-e2e-stack bash scripts/patrol/run.sh linux [--jobs 3] [groups...]`

## Critical Rules

- **Identifiers only (enforced by `check-ids.sh`):** always interact via `Semantics(identifier:)` using `patrol_test/support/` helpers (`byId`, `tapId`, `type`, `pick`, `seeValue`). Never use `find.text(` selectors; if an identifier is missing in `lib/`, stop and report it rather than editing `lib/` inside an E2E task.
- **Shortest-path setup:** seed fixtures via `workshop-e2e-stack/db/scenarios/*.sh` + `scripts/api.sh` (or SQL) and drive the UI only for the behavior under test. Keep 1 file = 1 isolated journey; reuse `customers_base` when no custom seed is needed.
- **Proxy cleanup:** always restore `bash ../workshop-e2e-stack/scripts/proxy-mode.sh pass` after fault-injection tests.

## Read On Demand

| Before you... | Read |
| :--- | :--- |
| run the local stack, parallel jobs, or inspect trace/API logs | [../../workshop-e2e-stack/AGENTS.md](../../workshop-e2e-stack/AGENTS.md) |
| check root frontend rules and `Semantics` conventions | [../AGENTS.md](../AGENTS.md) |
