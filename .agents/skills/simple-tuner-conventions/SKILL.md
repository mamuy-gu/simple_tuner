---
name: simple-tuner-conventions
description: >-
  Project-specific rules for simple_tuner: FVM commands, lint configuration,
  Bloc events and states, and Russian UI text. Use when working in this
  repository; reusable Dart and Flutter rules live in the general skills.
metadata:
  source: local
---

# simple_tuner conventions

Reusable Dart rules: `effective-dart`, `dart-modern-features`,
`dart-dot-shorthands`, `dart-code-style`, `dart-class-member-order`.

Reusable Flutter rules: `flutter-layout-spacing`, `bloc-cubit`,
`flutter-bloc-conventions`, `flutter-bloc-architecture`,
`flutter-bloc-ui-performance`, `material-3`.

## Project formatting

- 120 columns and `trailing_commas: preserve`, configured in
  `analysis_options.yaml`.
- Run `fvm dart format lib test`.
- Parameter, collection and type style: `dart-code-style`.

## Lints

`analysis_options.yaml` is a self-contained copy of `eta_lints` adjusted for
Dart 3.14. Do not import `eta_lints` or `flutter_lints`.

## Bloc

Naming follows `flutter-bloc-conventions`; state boundaries, dependencies,
lifecycle and tests follow `flutter-bloc-architecture`; widget subscriptions and
rebuild scope follow `flutter-bloc-ui-performance`.

Events are `Tuner` + past tense: `TunerStarted`, `TunerPresetSelected`,
`TunerStringSelected`, `TunerNoiseSuppressionToggled`, `TunerPitchUpdated`.
The app adds `TunerStarted` automatically at startup; listening continues until
the BLoC closes.

States are sealed and mutually exclusive: `TunerInitial`,
`TunerPermissionDenied`, `TunerListening`, `TunerError`.

## Language and UI

- Code, comments and commit messages are English; user-facing text is Russian.
- Material Design 3, dark theme. Consult `material-3` before building screens.
- Use `flutter-layout-spacing`: `Column`/`Row`/`Wrap` spacing instead of
  `SizedBox` gaps, and `Padding` for edges.
