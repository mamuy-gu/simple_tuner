# Project instructions

<!-- Copy this file to AGENTS.md and fill the placeholders. Keep it short:
     only rules that must apply in every session. Move task procedures to
     SKILL.md, and tool-enforced rules to configs. See docs/ai/POLICY.md. -->

## Project profile

- SDK: `{{SDK_MANAGER}}` with {{FRAMEWORK}} {{VERSION}} (`{{SDK_CONFIG}}`);
  never call the global `{{SDK_BINARY}}`/`dart`.
- Platforms: {{PLATFORMS}}.
- State: {{STATE_MANAGEMENT}}.
- UI: {{UI_SYSTEM}}; user-facing text in {{UI_LANGUAGE}}.
- Tests: {{TEST_STACK}}.
- CI: {{CI}} (`{{CI_COMMANDS}}`).
- Lints: `{{LINT_CONFIG}}` plus {{EXTRA_LINTERS}}.
- Code generation: {{CODE_GENERATION}}.
- Language: code, comments and commit messages are English.
- Checks after a code change: {{CHECK_COMMANDS}}.

## Project structure

{{PROJECT_STRUCTURE}}

## Mandatory skills

- Before Dart/Flutter code: `{{DART_STYLE_SKILLS}}`.
- State management: `{{STATE_SKILLS}}`.
- UI: `flutter-theming-and-ui`, then `{{UI_REFERENCE_SKILL}}`.
- Tests: `flutter-testing`.
- Build/CI: `flutter-build-and-ci`.
- After editing `{{SOURCE_DIR}}/**/*.dart`: `flutter-hot-reload`.
- Changing skills or this file: `ai-context-maintenance`.

## Invariants

- {{INVARIANT_1}}
- {{INVARIANT_2}}
- Configs are the source of truth; do not duplicate their values here.

## MCP servers

- {{MCP_SERVERS}}

## AI context layout

See `docs/ai/POLICY.md`; the task-skill catalog is
`docs/ai/SKILL-CATALOG.md`.
