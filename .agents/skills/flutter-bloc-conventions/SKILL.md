---
name: flutter-bloc-conventions
description: Official Bloc naming conventions and the official bloc_lint rule set. Use when naming or reviewing Bloc/Cubit classes, events, states or files, or when setting up or fixing the bloc linter.
metadata:
  source: bloclibrary.dev
---

# flutter_bloc conventions and lints

Pair with the `bloc-cubit` skill for API usage and lifecycle, with
`flutter-bloc-architecture` for state design, boundaries, concurrency and
testing, and with `flutter-bloc-ui-performance` for widget subscriptions. This
skill covers names and the official linter.

## Names

Events are past tense — `BlocSubject` + optional noun + verb. The base class is
`BlocSubjectEvent`, the first event is `BlocSubjectStarted`.

```dart
sealed class AuthenticationEvent {}

final class AuthenticationStarted extends AuthenticationEvent {}

final class AuthenticationLogoutPressed extends AuthenticationEvent {}
```

States are nouns. Sealed subclasses are `BlocSubject` + `Initial` | `InProgress`
| `Success` | `Failure`; the base class is `BlocSubjectState`.

```dart
sealed class AuthenticationState {}

final class AuthenticationInitial extends AuthenticationState {}

final class AuthenticationInProgress extends AuthenticationState {}

final class AuthenticationSuccess extends AuthenticationState {}

final class AuthenticationFailure extends AuthenticationState {}
```

A single state class is `BlocSubjectState` with an enum `BlocSubjectStatus` of
`initial`, `loading`, `success`, `failure`.

One bloc or cubit per file — `counter_cubit.dart`, `authentication_bloc.dart`.
Generate with `bloc new cubit --name counter` / `bloc new bloc --name
authentication` instead of inlining them in a widget file.

## Linter

`bloc_lint` is the official rule set (needs Dart >= 3.14). Setup:

```bash
fvm dart pub add dev:bloc_lint
fvm dart pub global activate bloc_tools
```

`analysis_options.yaml` — `include` takes a list, so keep the Flutter lints:

```yaml
include:
  - package:flutter_lints/flutter.yaml
  - package:bloc_lint/recommended.yaml
```

Run it:

```bash
fvm dart pub global run bloc_tools:bloc lint .
```

Recommended rules: `avoid_flutter_imports`, `avoid_public_bloc_methods`,
`avoid_public_fields`, `prefer_file_naming_conventions`,
`prefer_void_public_cubit_methods`. Also available: `avoid_build_context_extensions`,
`prefer_bloc`, `prefer_build_context_extensions`, `prefer_cubit`.

What the recommended set means in code:
- UI talks to a `Bloc` through `add(event)` only — no public helper methods.
- Public `Cubit` methods are `void`; callers read data from `state`.
- Blocs and cubits import `package:bloc` / `package:flutter_bloc`, never Flutter
  widgets; state and event classes expose no public fields.
- Each bloc or cubit lives in its own `<subject>_bloc.dart` / `<subject>_cubit.dart`.
