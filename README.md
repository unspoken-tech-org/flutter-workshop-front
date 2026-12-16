# Eletroluk Workshop Management System — Desktop & Web Client

[![CI](https://github.com/unspoken-tech-org/flutter-workshop-front/actions/workflows/ci.yml/badge.svg)](https://github.com/unspoken-tech-org/flutter-workshop-front/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/unspoken-tech-org/flutter-workshop-front)](https://github.com/unspoken-tech-org/flutter-workshop-front/releases)
![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart 3.8](https://img.shields.io/badge/Dart-3.8-0175C2?style=flat&logo=dart&logoColor=white)

Production **Flutter** client (Windows, Linux, and Web) in daily use by a 6-person appliance repair team at **Eletroluk** to manage service orders, customer devices, diagnostics, WhatsApp notifications, and itemized payments.

> **Part of the Eletroluk Full-Stack System:** this client consumes the Spring Boot 3.5 / PostgreSQL backend in [`workshop_rest_api`](https://github.com/unspoken-tech-org/workshop_rest_api), sharing an OpenAPI-governed contract, RS256 JWT + device-bound authentication, and RFC 9457 `ProblemDetail` error handling — verified end-to-end by [`workshop-e2e-stack`](https://github.com/unspoken-tech-org/workshop-e2e-stack) and governed by [`workshop-coord`](https://github.com/unspoken-tech-org/workshop-coord).

---

## System Integration

```mermaid
flowchart LR
    UI["Flutter Pages & Controllers<br/>(Provider · GoRouter · Semantics)"]
    Repo["Domain Repositories<br/>(ServiceOrder · CustomerDevice · Customer · Catalog)"]
    Net["ApiClient (Dio)<br/>Result · RFC 9457 · SecurityInterceptor"]
    Keyring["OS Keyring<br/>(flutter_secure_storage)"]
    API["workshop_rest_api<br/>(Spring Boot 3.5 · RS256 JWT)"]
    Rel["GitHub Releases<br/>(Windows + Android Installers, Auto-Update)"]

    UI --> Repo --> Net --> API
    Net <--> Keyring
    UI -.->|UpdateService| Rel
```

## Product Preview

*Screenshots captured against the isolated synthetic E2E dataset (no real customer data).*

| Operational Dashboard | Service Orders Queue |
| :---: | :---: |
| ![Operational Dashboard](docs/media/dashboard.png) | ![Service Orders Queue](docs/media/service-orders.png) |
| **Service Order Detail & Payments** | **Customer Profile & Devices** |
| ![Service Order Detail](docs/media/service-order-detail.png) | ![Customer Detail](docs/media/customer-detail.png) |

---

## Key Capabilities

- **Operational Dashboard:** Live overview of repair queues, active statuses, and workshop statistics.
- **Service Order & Customer Device Lifecycle:**
  - Paginated service order listing with infinite scroll, multi-filter search (status, customer, type, brand, model, date range), and resilient error recovery.
  - Dedicated `customer_devices` and `service_orders` workflows aligned with the backend `v2.0.0` domain model.
  - Repair detail view with diagnostics, observations, customer contacts, notification templates, and WhatsApp message workflows.
- **Customer Management:** Directory, fast search, CPF/CNPJ registration, notes, and linked repair history.
- **Exact Payment Tracking:** Itemized payment recording backed by an integer-cent value object (`Money(int cents)`) to prevent floating-point rounding bugs.
- **Automated Delivery (Windows & Android):** Built-in startup update checker (`UpdateService`) that downloads, verifies (SHA-256), and opens the installer, paired with [automated Windows and Android builds on GitHub Releases](.github/workflows/release-flutter-windows.yml).

---

## Engineering & Architecture Highlights

Designed with patterns that transfer directly across any modern full-stack or frontend ecosystem:

- **Explicit Composition Root & Fail-Fast Config:** Startup configuration is parsed once in [`AppConfig.fromEnvironment()`](lib/core/config/app_config.dart); invalid setups render a dedicated `ConfigErrorApp` instead of failing mid-session. All services, repositories, HTTP clients, and secure storage instances are wired via constructor injection in [`AppDependencies.create()`](lib/core/di/app_dependencies.dart).
- **Typed Error Handling & RFC 9457 Contract:** All network calls flow through [`ApiClient`](lib/core/http/) and return an explicit `Result<T>` (`Ok` / `Err`) backed by an exhaustive `AppFailure` hierarchy ([`lib/core/result/`](lib/core/result/)) that parses **RFC 9457 `ProblemDetail`** payloads from the API.
- **Security & Session Lifecycle:** Device-bound API keys stored in the OS keyring (`flutter_secure_storage`), synchronized RS256 JWT access/refresh token renewal (`SecurityInterceptor` + `AuthService`), and payload-safe logging ([`lib/core/logging/`](lib/core/logging/)) that redacts tokens and sensitive customer data.
- **Testing & Full-Stack E2E Automation:** **140+ test files** spanning unit, widget, and integration tests, enforced on every PR by [`.github/workflows/ci.yml`](.github/workflows/ci.yml) (`dart format`, `flutter analyze`, `flutter test`). Interactive controls expose explicit `Semantics` identifiers (`<page>.<element>`) verified against the **70+ Maestro flows** in [`workshop-e2e-stack`](https://github.com/unspoken-tech-org/workshop-e2e-stack) running on Flutter Web, the real Spring Boot API, a fault-injection proxy, and ephemeral `tmpfs` PostgreSQL.
- **AI-Ready Engineering Governance:** Coding standards, layer boundaries, and verification rules are documented in [`AGENTS.md`](AGENTS.md), [`CONVENTIONS.md`](CONVENTIONS.md), and the multi-repo governance hub [`workshop-coord`](https://github.com/unspoken-tech-org/workshop-coord).

---

## Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Framework & Language** | Flutter (Windows, Linux, Web), Dart `^3.8.2` |
| **State Management & DI** | `provider` (`ChangeNotifier`), explicit `AppDependencies` composition root |
| **Networking & Contracts** | `dio`, `ApiClient` with `Result<T>` & RFC 9457 `ProblemDetail` |
| **Routing** | `go_router` with auth guards |
| **Security & Storage** | `flutter_secure_storage`, `jwt_decoder`, `crypto`, `synchronized` |
| **Testing & CI/CD** | `flutter_test`, `integration_test`, Maestro E2E ([`workshop-e2e-stack`](https://github.com/unspoken-tech-org/workshop-e2e-stack)), `flutter_lints`, GitHub Actions (CI + Windows installer releases) |

---

## Project Structure

```text
lib/
├── core/
│   ├── config/          # Environment validation (AppConfig)
│   ├── di/              # Composition root (AppDependencies)
│   ├── http/            # ApiClient, interceptors, RFC 9457 parsing
│   ├── logging/         # Structured logger & LogSanitizer
│   ├── money/           # Exact integer-cent Money value object
│   ├── result/          # Result<T> (Ok / Err) & AppFailure hierarchy
│   ├── route/           # GoRouter setup & auth guards
│   ├── security/        # OS keyring storage & device binding
│   └── whatsapp/        # WhatsApp message formatting helpers
├── models/              # Domain models & DTOs
├── pages/               # home, service_orders, customer_devices, customers, settings, setup, splash
├── repositories/        # catalog, customer, customer_device, service_order, notification_template, whatsapp
├── services/            # auth, payment, customer_contact, update, and domain API services
└── widgets/             # Design system, forms, tables, and shared UI components
```

---

## Running Locally

Start the backend first from [`workshop_rest_api`](https://github.com/unspoken-tech-org/workshop_rest_api#quick-start), then configure and run the client.

Build configuration is injected via `--dart-define-from-file` (`AppConfig`). Active `.env` files are git-ignored and **no secrets or API keys are committed** — the tracked `.env-local`, `.env-qa`, and `.env-prd` presets contain only non-sensitive environment metadata (such as base URLs and repository coordinates) used by `scripts/set_env.sh`.

```bash
git clone https://github.com/unspoken-tech-org/flutter-workshop-front.git
cd flutter-workshop-front

# Select local preset (copies .env-local -> .env)
bash scripts/set_env.sh local

# Run on Linux desktop (or -d windows / -d chrome)
flutter run -d linux --dart-define-from-file=.env
```

<details>
<summary>Debug options: isolated storage & multi-environment testing</summary>

When testing against a secondary environment (such as QA) in debug mode, isolate keyring credentials without overwriting your default setup:

```bash
flutter run -d linux \
  --dart-define-from-file=.env-qa \
  --dart-define=STORAGE_NAMESPACE=qa \
  --dart-define=RESET_STORAGE=true
```

To skip onboarding and authenticate automatically in debug mode, append `--dart-define=DEV_API_KEY=<your-dev-api-key>`.

</details>

---

## Quality Checks & Tests

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

---

## License

Proprietary software developed for internal operational use at Eletroluk. Shared publicly as a production engineering reference.
