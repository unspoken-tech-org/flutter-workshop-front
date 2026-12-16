# Releases and Tags: Front

General branch, PR, and deploy policy: [workshop-coord/GIT_AND_DEPLOY.md](../../../workshop-coord/GIT_AND_DEPLOY.md).

Never create, move, or delete a tag unless the user explicitly asks: `vX.Y.Z` publishes the update that every installed Windows and Android app offers to its user, and only a new release supersedes it. Workflow: `.github/workflows/release-flutter-windows.yml`.

- **Semver:** minor = feature, patch = fix, major = breaking change.
- **`pubspec.yaml`:** bump `version:` to `X.Y.Z` in the PR before tagging. The workflow rejects any tag whose `X.Y.Z` diverges from `pubspec.yaml`.
- **One tag, two installers:** every tag builds the Windows `.exe` and the Android `.apk` (`Eletroluk.WorkShop-X.Y.Z<suffix>.apk`). The release stays a draft until both are uploaded and checked; if either build fails, nothing is published. Re-run the failed jobs within 3 days (artifact retention); after that, re-run all jobs.
- **No `.sha256` for the APK:** installed Windows apps validate the `.exe` with the first `.sha256` in the release, so an APK checksum would break auto-update on every PC. The workflow rejects it; never add one by hand.
- **Android signing:** release builds need `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD`, and never fall back to the debug key (use `--debug` for development). The workflow reads the GitHub Secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD`.
- **Keystore:** created and kept by the user, with a backup outside GitHub (Secrets cannot be read back). If it is lost, no new APK installs over the current one: every phone must uninstall, losing its login, and install again. Never commit it.
- **Update channels:** the workflow bakes the full tag into the build as `RELEASE_TAG`, and the Windows and Android apps derive their channel from it:
  - `vX.Y.Z`, no tag, or any other suffix → final releases only.
  - `vX.Y.Z-rc.N` → newer production RCs and final releases.
  - `vX.Y.Z-rc.N-qa` → newer `-rc.N-qa` only, never a final release or a production RC.

  Other pre-releases (`-test`) are never offered to anyone. An RC published before `RELEASE_TAG` existed does not know its channel: replace it by hand once with a newer RC.
- **Android updates from inside the app:** it checks on startup and in "Atualizações", downloads the `.apk`, verifies it, and opens the system installer; login and preferences are kept.
  - The expected SHA-256 is the `digest` GitHub computes for the `.apk` asset. Without a valid digest the app only offers the browser.
  - A release without an `.apk` does not exist for Android.
  - The first version with this feature must be installed by hand: download its `.apk` from the release page and install it over the current app. Each phone then asks once for permission to install apps from this source.
- **QA (optional):** run locally from `feature/<module-slug>` pointing to the QA API (or, if a test installer is needed, use tag `vX.Y.Z-rc.N-qa`, which creates a pre-release against the QA API that updates only to newer `-rc.N-qa` tags; any other `-qa` tag ships without `GITHUB_OWNER`/`GITHUB_REPO` and never checks for updates; its APK is "Eletroluk QA", `com.eletroluk.workshop.qa`, and installs next to the production app).
- **Production:** final `vX.Y.Z` tag on a commit already on `main` (or `release/*`), **with the required API version already live in production**.
- **Tag command:** `git tag -a vX.Y.Z -m "<release notes in pt-BR>" <sha> && git push origin vX.Y.Z` (the final tag message is displayed to users in the in-app update dialog; an RC shows the GitHub-generated notes instead).
