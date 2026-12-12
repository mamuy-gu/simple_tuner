# AI context policy

This repository keeps its AI setup in three layers. The same model is meant to
be copied to other Flutter projects: portable rules live in skills, project
bindings live in `AGENTS.md`.

## One home per rule

| Kind of rule | Home | Test |
| --- | --- | --- |
| Enforced by a tool | Configs: `.fvmrc`, `analysis_options.yaml`, `skills_lint.yaml`, `.github/workflows/` | Can a command fail the build when the rule is broken? |
| Applies to every session and is short | "Project profile" block in `AGENTS.md` | Must the agent know it before choosing a task? |
| Applies only to a task | `SKILL.md` under `.agents/skills/` | Would it be noise in unrelated sessions? |

Do not copy the same rule into several layers. `AGENTS.md` may point to a skill
or a config, but it must not restate its content.

## Layers

### Configs

The enforceable truth:

- `.fvmrc` — pinned Flutter SDK.
- `analysis_options.yaml` — formatter width, analyzer errors and lints.
- `skills_lint.yaml` and `test/skills_lint_test.dart` — skill validation.
- `.github/workflows/deploy.yml` — the CI gate and the web deploy.
- `skills-lock.json` — the installed skill set.

A config value is never copied into prose. Skills and `AGENTS.md` refer to the
config instead.

### Project profile (`AGENTS.md`)

Short facts that must be known before any task: SDK manager, platforms, state
management, UI system and language, test stack, CI, lints, and the list of
mandatory skills. This is the only file that is different in every project.

### Skills (`.agents/skills`)

Task-scoped procedures. Local skills are committed to git and are not listed in
`skills-lock.json`; installed skills are copied and must not be edited.

### Catalog (`docs/ai/SKILL-CATALOG.md`)

The task map: which portable skill covers a task, which installed skills
support it, and which slots are kept for other projects or later.

## Portable skills

A skill is portable when:

- its name contains no project name and no library name;
- its body contains no project commands, paths, package names, or natural
  language;
- it reads the values it needs from the "Project profile" block in `AGENTS.md`;
- it covers one task, and its description states the trigger.

Project-specific rules belong to the profile. If a library name is unavoidable,
put it in the profile and keep the skill about the task: `flutter-networking-and-dtos`
describes DTO mapping and cancellation, while Dio, Retrofit or `http` live in the
profile.

## Sharing with another project

Variant 1 (current): copy `docs/ai/AGENTS.template.md`, fill in the profile, and
copy the needed `flutter-*` skills from `.agents/skills/`. Install the external
base set listed in `docs/ai/SKILL-CATALOG.md`.

Variant 2 (when two or more projects use the setup): publish the portable skills
as a git source and install them with
`npx skills add <owner>/<repo> --skill 'flutter-*'`. Keep the profile local and
review updates before merging.

## Checklist for a new project

1. Copy `docs/ai/AGENTS.template.md` to `AGENTS.md`.
2. Fill the "Project profile" block.
3. Copy the portable `flutter-*` skills that the project needs.
4. Install the external skills listed in `docs/ai/SKILL-CATALOG.md`.
5. Run the skills lint and the test command from the profile.
6. Do not edit installed skill copies; update them with the skills CLI instead.

## Smells

- The same rule appears in `AGENTS.md`, a skill, and a config.
- A skill is named after the project or a library.
- A skill contains `fvm`, a repository path, or the UI language.
- `AGENTS.md` grows because a procedure was added instead of a skill.
- An installed skill is edited in place.
