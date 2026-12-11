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

Pair with `effective-dart`, `dart-modern-features`, `dart-dot-shorthands`,
`dart-class-member-order`, `flutter-bloc-conventions`,
`flutter-bloc-architecture`, `flutter-bloc-ui-performance`, `bloc-cubit` and
`material-3`.

## Formatting

- 120 columns, set by `formatter.page_width` in `analysis_options.yaml`.
- `trailing_commas: preserve`; run `fvm dart format lib test`.
- One parameter stays on the same line. Two or more go one per line with a
  trailing comma.
- No element types on collection literals: `[1, 2]`, `{'a': 1}`, not
  `<int>[1, 2]`. An empty literal without a context still needs one:
  `final frames = <Float32List>[];`.
- Infer types for fields and constants from initializers, including global and
  static constants: `const kA4Hz = 440.0;`, `const kTuningPresets = [...]`,
  `var _counter = 0;`. Keep explicit types for fields without initializers and
  uninitialized public API.
- Use enum, named-constructor and static-member dot shorthands per
  `dart-dot-shorthands`; write the class name for unnamed constructors (`.new`
  is not used).

## Lints

`analysis_options.yaml` is a self-contained copy of `eta_lints` adjusted for
Dart 3.14. Do not import `eta_lints` or `flutter_lints`.

## Class layout

Follow `dart-class-member-order`: constructors, constants, static members,
final fields, mutable fields, getters and setters, operators, methods, `build`,
then equality and diagnostics.

## Bloc

Naming follows `flutter-bloc-conventions`; state boundaries, dependencies,
lifecycle and tests follow `flutter-bloc-architecture`; widget subscriptions and
rebuild scope follow `flutter-bloc-ui-performance`.

Events are `Tuner` + past tense: `TunerStarted`, `TunerPresetSelected`,
`TunerStringSelected`, `TunerPitchUpdated`. The app adds `TunerStarted`
automatically at startup; listening continues until the BLoC closes.

States stay as specified by the task: `TunerInitial`, `TunerPermissionDenied`,
`TunerListening`, `TunerError`. They are mutually exclusive, so this feature
uses sealed states instead of a single status class.

## Language and UI

- Code, comments and commit messages are English; user-facing text is Russian.
- Material Design 3, dark theme. Consult `material-3` before building screens.
