# Project instructions

Flutter app pinned to Flutter 3.50.2 via FVM. Always run tooling through FVM
(`fvm flutter ...`, `fvm dart ...`); never call a global `flutter`/`dart`.

## Code style and naming

Load `simple-tuner-conventions` before writing or refactoring Dart or Flutter
code. Also load the reusable Dart style skills it references:
`dart-code-style`, `dart-dot-shorthands` and `dart-class-member-order`. They
cover formatting, collection and parameter style, member order, dot shorthands,
lints, Bloc event names and Russian UI text.

## Flutter hot reload

Whenever you edit or modify any `.dart` file under `lib/`:

1. **When to skip**
   - **Files outside `lib/`**: only trigger hot reload or hot restart for
     edits under `lib/`. Do not trigger for `test/**`, `integration_test/**`,
     `benchmark/**`, `test_driver/**` or `example/**`.
   - **Comments & documentation**: do not trigger when changes only affect
     comments, docstrings, or whitespace.

2. **Discover & connect**
   - Discover running app instances with the `dtd` MCP tool
     (`listDtdUris`, then `connect`) from the Dart MCP server.

3. **Trigger hot reload / hot restart**
   - Call the `hot_reload` MCP tool right after changes to UI widgets
     (including `build` methods) or simple methods.
   - Call the `hot_restart` MCP tool if fundamental logic, state
     initialization (e.g. `initState`), global/static state, or `main()`
     changed.

## Skills

Skills live in `.agents/skills/`; local ones are not tracked in
`skills-lock.json`.

Refresh and validate:

```bash
npx --yes skills update
fvm dart run skills@ get --agent generic -p skills_lint --all
fvm dart run skills_lint
```

`fvm flutter test` also runs `test/skills_lint_test.dart`, so an invalid skill
fails the test suite.

## MCP servers

- `dart` — Dart and Flutter MCP server (`dart mcp-server`): analysis, runtime
  errors, hot reload, pub, tests.

## UI

Material 3, Russian UI. Consult the `material-3` skill before building or
restyling screens.
