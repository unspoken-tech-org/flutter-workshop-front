# Releases and tags: front

Política geral de branches, PRs e deploys: `../workshop-coord/GIT_AND_DEPLOY.md`.

Never create, move or delete a tag unless the user asks: `vX.Y.Z` publishes the installer every app installs on its own from `/releases/latest`, and only a new release undoes it. Workflow: `.github/workflows/release-flutter-windows.yml`.

- **Semver:** minor = feature, patch = fix, major = breaking change.
- **`pubspec.yaml`:** atualizar `version:` para `X.Y.Z` no PR antes da tag. O workflow recusa tag cujo `X.Y.Z` divirja do `pubspec.yaml`.
- **QA (opcional):** rodar localmente a partir de `feature/<module-slug>` apontando para a API de QA (ou, se precisar de instalador de teste, usar tag `vX.Y.Z-rc.N-qa`, que gera pré-release sem `GITHUB_OWNER`/`GITHUB_REPO`).
- **Produção:** tag `vX.Y.Z` em commit já na `main` (ou `release/*`), **com a versão da API necessária já em produção**.
- `git tag -a vX.Y.Z -m "<notas em pt-BR>" <sha> && git push origin vX.Y.Z` (a mensagem da tag final aparece no diálogo de atualização para o usuário).
