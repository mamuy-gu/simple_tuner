---
name: simple-tuner-conventions
description: >-
  Project-specific rules for simple_tuner: FVM commands, lint configuration,
  Bloc startup lifecycle, and Russian UI text. Use when working in this
  repository; reusable Dart and Flutter rules live in the general skills.
metadata:
  source: local
---

# simple_tuner conventions

Reusable Dart rules: `dart-modern-features`, `dart-dot-shorthands`,
`dart-code-style`, `dart-class-member-order`.

Reusable Flutter rules: `flutter-layout-spacing`, `flutter-bloc-conventions`,
`flutter-bloc-architecture`, `flutter-bloc-ui-performance`, `material-3`.

Always load `dart-code-style`, `dart-dot-shorthands` and
`dart-class-member-order` (see `AGENTS.md`); load the rest when their topic
comes up. Those three project skills override external ones where they disagree.

## Project formatting

- 120 columns and `trailing_commas: preserve`, configured in
  `analysis_options.yaml`.
- Run `fvm dart format lib test`.
- Parameter, collection and type style: `dart-code-style`.

## Lints

`analysis_options.yaml` is a self-contained copy of `eta_lints` adjusted for
Dart 3.14. Do not import `eta_lints` or `flutter_lints`.

Bloc rules run through `bloc_lint` (`fvm dart run bloc_tools:bloc lint .`);
the full setup lives in `flutter-bloc-conventions`.

## Bloc

Follow `flutter-bloc-conventions`, `flutter-bloc-architecture` and
`flutter-bloc-ui-performance`.

`TunerStarted` is added automatically in `main.dart`; the BLoC listens
continuously until it is closed. There is no manual start/stop action.

## Language and UI

- Code, comments and commit messages are English; user-facing text is Russian.
- Material Design 3, dark theme. Consult `material-3` before building screens.
