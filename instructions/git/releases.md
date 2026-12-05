# Releases and Tags: Front

General branch, PR, and deploy policy: [workshop-coord/GIT_AND_DEPLOY.md](../../../workshop-coord/GIT_AND_DEPLOY.md).

Never create, move, or delete a tag unless the user explicitly asks: `vX.Y.Z` publishes the installer that every app auto-installs from `/releases/latest`, and only a new release supersedes it. Workflow: `.github/workflows/release-flutter-windows.yml`.

- **Semver:** minor = feature, patch = fix, major = breaking change.
- **`pubspec.yaml`:** bump `version:` to `X.Y.Z` in the PR before tagging. The workflow rejects any tag whose `X.Y.Z` diverges from `pubspec.yaml`.
- **QA (optional):** run locally from `feature/<module-slug>` pointing to the QA API (or, if a test installer is needed, use tag `vX.Y.Z-rc.N-qa`, which creates a pre-release without `GITHUB_OWNER`/`GITHUB_REPO`).
- **Production:** final `vX.Y.Z` tag on a commit already on `main` (or `release/*`), **with the required API version already live in production**.
- **Tag command:** `git tag -a vX.Y.Z -m "<release notes in pt-BR>" <sha> && git push origin vX.Y.Z` (the final tag message is displayed to users in the in-app update dialog).
