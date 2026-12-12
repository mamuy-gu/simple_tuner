# simple_tuner

Simple chromatic tuner built with Flutter.

Supported platforms: Android, iOS, Web.

## Requirements

- [FVM](https://fvm.app) — the Flutter SDK version is pinned in `.fvmrc` (3.50.2).

## Getting started

```bash
fvm install
fvm flutter pub get
fvm flutter run
```

## Checks

```bash
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter analyze
fvm flutter test
```

## AI setup

Project rules for coding agents live in `AGENTS.md`; task skills live in
`.agents/skills/`. The layering policy, the skill catalog and a template for
other projects are in `docs/ai/`.
