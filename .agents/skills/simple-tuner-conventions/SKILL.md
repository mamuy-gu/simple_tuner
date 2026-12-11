---
name: simple-tuner-conventions
description: >-
  Use when writing, reviewing, formatting or refactoring Dart and Flutter code
  in simple_tuner, naming Bloc events, or choosing collection and parameter
  style.
metadata:
  source: local
---

# simple_tuner conventions

Pair with `effective-dart`, `dart-modern-features`,
`flutter-bloc-conventions` and `material-3`.

## Formatting

- 120 columns, set by `formatter.page_width` in `analysis_options.yaml`.
- `trailing_commas: preserve`; run `fvm dart format lib test`.
- One parameter stays on the same line. Two or more go one per line with a
  trailing comma.
- No element types on collection literals: `[1, 2]`, `{'a': 1}`, not
  `<int>[1, 2]`. An empty literal without a context still needs one:
  `final frames = <Float32List>[];`.
- Infer private field and test constant types from initializers:
  `var _counter = 0;`, `final _responses = ReceivePort();`,
  `const _detector = PitchDetector();`. Keep explicit types for fields without
  initializers and for public API.
- Use dot shorthands when the context type is known: `id: .chromatic`,
  `presetsFor(.guitar)`, `colorScheme: .fromSeed(...)`. Skip them when the
  member belongs to another type (`Icons.add`) or there is no context.

## Lints

`analysis_options.yaml` is a self-contained copy of `eta_lints` adjusted for
Dart 3.14. Do not import `eta_lints` or `flutter_lints`.

## Bloc

Events are `Tuner` + past tense: `TunerStarted`, `TunerStopped`,
`TunerPresetSelected`, `TunerStringSelected`, `TunerPitchUpdated`.

States stay as specified by the task: `TunerInitial`, `TunerPermissionDenied`,
`TunerListening`, `TunerError`.

## Language and UI

- Code, comments and commit messages are English; user-facing text is Russian.
- Material Design 3, dark theme. Consult `material-3` before building screens.
