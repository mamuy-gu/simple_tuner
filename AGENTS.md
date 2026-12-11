# Project instructions

Flutter app pinned to Flutter 3.50.2 via FVM. Always run tooling through FVM
(`fvm flutter ...`, `fvm dart ...`); never call a global `flutter`/`dart`.

## Flutter hot reload

Rule source: `flutter/agent-plugins` → `rules/flutter-hot-reload.md`.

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

## Agent skills

Skills live in `.agents/skills/` and are tracked in `skills-lock.json`.

- Official Flutter skills — `flutter/agent-plugins` (`flutter-*`).
- Official Dart skills — `dart-lang/skills` (`dart-*`).
- Modern Dart features — `kevmoo/dash_skills` (`dart-modern-features`).
- Effective Dart — `evanca/flutter-ai-rules` (`effective-dart`).
- Local `dart-private-named-parameters` — Dart 3.12 private named parameters
  (`this._x`); not tracked in `skills-lock.json`.
- Material Design 3 — `hamen/material-3-skill` (`material-3`).
- Bloc/Cubit — `andrewyng/context-hub` (`bloc-cubit`) plus the local
  `flutter-bloc-conventions` (names, `bloc_lint`); the local one is not tracked
  in `skills-lock.json`, so `skills update` leaves it alone.
- Simplicity — `DietrichGebert/ponytail` (`ponytail`), pinned to **lite**: build
  what was asked, name the smaller alternative in one line and let the user
  pick. "ponytail full" / "ponytail ultra" / "normal mode" switch it.
- Package skills — installed from the `skills_lint` dev dependency with
  `fvm dart run skills@ get --agent generic -p skills_lint --all`
  (`skills-lint-setup`, `skills-lint-validation`).

Refresh and validate:

```bash
npx --yes skills update
fvm dart run skills@ get --agent generic -p skills_lint --all
fvm dart run skills_lint
```

`fvm flutter test` also runs `test/skills_lint_test.dart`, so an invalid
skill fails the test suite.

## Style

Line width is 120 characters, set by `formatter.page_width` in
`analysis_options.yaml`; `fvm dart format lib test` enforces it. The SDK has no
120-column lint (`lines_longer_than_80_chars` is hardcoded to 80), so formatting
is the enforcement point and that lint stays disabled.

`formatter.trailing_commas` is `preserve`: a trailing comma in a parameter or
argument list keeps it one item per line. Add trailing commas to multi-parameter
constructors and methods so their signatures stay vertical instead of stretching
across the width.

The lint set is self-contained: it is a copy of `eta_lints` from
`etalon_mobile`, adjusted for Dart 3.14. Do not import `eta_lints` or
`flutter_lints`; `flutter_lints` is no longer a dependency.

Use dot shorthands when the context type is known: enum values (`id: .chromatic`,
`presetsFor(.guitar)`) and named constructors (`colorScheme: .fromSeed(...)`,
`StreamController<AudioFrame> _frames = .broadcast();`). Skip them when the
member belongs to another type (`Icons.add`, `Isolate.immediate`) or there is no
context type.

Fields with an initializer let inference name the type: `var _counter = 0;`,
`final _responses = ReceivePort();`, `const _detector = PitchDetector();`. Keep
explicit types for fields without an initializer and for public API. When the
field type was the context for a dot shorthand, spell the type once in the
initializer: `final _frames = StreamController<AudioFrame>.broadcast();`.

Do not write element types on collection literals (`[1, 2]`, `{'a': 1}`, not
`<int>[1, 2]`); inference handles them. An empty literal without a context still
needs its element type, for example `final frames = <Float32List>[];`.

Bloc events are `Tuner` + past tense: `TunerStarted`, `TunerStopped`,
`TunerPresetSelected`, `TunerStringSelected`, `TunerPitchUpdated`.

Every class constructor and method parameter goes on its own line with a
trailing comma, including single parameters.

## MCP servers

- `dart` — Dart and Flutter MCP server (`dart mcp-server`): analysis, runtime
  errors, hot reload, pub, tests.

## UI

The app targets Material Design 3. Consult the `material-3` skill before
building or restyling screens.
