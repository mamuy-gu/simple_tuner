# Project instructions

## Project profile

- SDK: FVM with Flutter 3.50.2 (`.fvmrc`); run every command through
  `fvm flutter ...` / `fvm dart ...`, never a global `flutter`/`dart`.
- Platforms: Android, iOS, Web.
- State: `flutter_bloc`. `main.dart` adds `TunerStarted` when the BLoC is
  created; the feature has no manual start or stop action.
- UI: Material 3, dark theme; user-facing text is Russian.
- Tests: `flutter_test`, `bloc_test`, hand-written fakes
  (`fvm flutter test`).
- CI: GitHub Actions to GitHub Pages (`.github/workflows/deploy.yml`) runs
  analyze, bloc lint, test, build web, deploy.
- Lints: `analysis_options.yaml` for formatter and analyzer, `bloc_lint` for
  state rules (`fvm dart run bloc_tools:bloc lint .`). Change them there.
- Language: code, comments, doc comments and commit messages are English.

## Mandatory skills

- Dart code: `dart-code-style`, `dart-dot-shorthands`,
  `dart-class-member-order`; `effective-dart` for style questions.
- State: `flutter-bloc-conventions`, `flutter-bloc-architecture`,
  `flutter-bloc-ui-performance`.
- UI: `flutter-theming-and-ui`, then `material-3`.
- Tests: `flutter-testing`.
- Build, CI, dependencies: `flutter-build-and-ci`.
- After editing `lib/**/*.dart`: `flutter-hot-reload`; skip comment-only edits.
- Skills, this file or `docs/ai/`: `ai-context-maintenance`.

## Skills

- Local skills live in `.agents/skills/` and are not listed in
  `skills-lock.json`. Installed skills come from the skills CLI and are never
  edited by hand.
- Refresh and validate: `npx --yes skills update`,
  `fvm dart run skills@ get --agent generic -p skills_lint --all`,
  `fvm dart run skills_lint`. `fvm flutter test` also runs
  `test/skills_lint_test.dart`.

## MCP servers

- `dart` (`dart mcp-server`): analysis, runtime errors, hot reload, pub, tests.

## AI context layout

- Policy: `docs/ai/POLICY.md`; task map: `docs/ai/SKILL-CATALOG.md`; template
  for other projects: `docs/ai/AGENTS.template.md`.
