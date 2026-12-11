---
name: dart-dot-shorthands
description: >-
  Use when writing or reviewing Dart code that can omit a type name before an
  enum value, constructor, static member, or constant. Covers dot shorthand
  context types, const expressions, limits and project rules.
metadata:
  source: https://dart.dev/language/dot-shorthands
---

# Dart dot shorthands

Requires Dart 3.10 or newer. This project uses Dart 3.14.

Use `.foo` whenever the surrounding context type is known and the compiler and
linter accept it. Do not add a redundant type annotation just to enable a
shorthand; use it where the type is already explicit or inferred from context.

## Context type

The context type is the type the surrounding expression is expected to have.
It comes from a variable declaration, parameter, return type, collection
element, switch case, or the left side of `==`/`!=`.

```dart
enum Status { running, stopped }
Status status = .running;
Status pick(bool run) => run ? .running : .stopped;
```

## Enums

Use shorthand in assignments, returns, arguments, switch cases, const
collections, and the right side of equality checks.

```dart
final chip = FilterChip(
  selected: state.mode == .automatic,
  label: const Text('Авто'),
);

SeekMode next = switch (mode) {
  .automatic => .automatic,
  .manual => .manual,
};

const List<Status> modes = [.running, .stopped];
```

## Constructors

Named and factory constructors use the same syntax, including generic classes:

```dart
final theme = ThemeData(colorScheme: .fromSeed(seedColor: seed));
final list = List<int>.filled(3, 0); // No shorthand without a context.
List<int> typed = .filled(3, 0);
const size = Size.fromHeight(56); // No context? Keep explicit.
void setSize(Size size) {}
setSize(const .fromHeight(56)); // Parameter type is the context.
```

Unnamed constructors use `.new`, mainly for fields or variables whose type is
already explicit, and for arguments or return types:

```dart
class PageState extends State<Page> {
  final ScrollController controller = .new();
}

ThemeData theme() => .new(brightness: .dark);

void configure(RecordConfig config) {}
configure(.new(encoder: .pcm16bits));
```

## Static members

Any static method, getter, or field can use shorthand when the context type is
its declaring type:

```dart
int port = .parse('8080');
BigInt zero = .zero;
```

## Const expressions

Shorthand works in constant contexts when the resolved member is const:

```dart
const Size size = .fromHeight(56);
const Color color = .new(0xFF4ADE80);
const List<Status> modes = [.running, .stopped];
```

## Limits

- **Broad context resolves the broad type.** `EdgeInsetsGeometry` exposes
  `zero`, `all`, `only`, and `fromLTRB`; `BorderRadiusGeometry` exposes `zero`
  and `circular`. Therefore `Padding(padding: const .all(24))` and
  `RoundedRectangleBorder(borderRadius: .circular(24))` work.
- **Subtype constructors are not inherited.** `ShapeBorder`, `Widget`,
  `Object?`, and `InlineSpan` do not expose the concrete subtype constructor.
  Keep `RoundedRectangleBorder`, `Text`, `AppBarTheme`, and `TextSpan` explicit
  in those contexts. `ThemeData.appBarTheme` is typed `Object?`, so keep
  `AppBarTheme(...)`.
- **Equality is asymmetric.** The shorthand must be on the right side:
  `status == .running` works; `.running == status` does not. A complex right
  side and a cast that erases the type do not work.
- **No context, no shorthand.** `final x = .new();`, `final status = .running;`,
  and expression statements such as `.log('x');` do not compile.
- **Operators don't pass context inward.** `center + .new(1, 2) * 3` has no
  context for `.new`; keep `Offset(...)` or add a typed local.
- **Chains.** The resolved value must match the original context type after the
  chain; `.fromCharCode(72).toLowerCase()` works for a `String` context.
- **Nullable and `FutureOr`.** Static members of `T` work for `T?` and
  `FutureOr<T>`, not for `Null` or `Future`.
- **No type annotation tax.** Do not turn `final controller = Controller();`
  into `final Controller controller = .new();` just to use `.new`; the inferred
  form is preferred in this project. Use `.new` for return types, parameters,
  typed fields, and const collections.

## Lints

`unnecessary_constructor_name` does not flag shorthand `.new`; it only flags
`Type.new(...)`. `omit_local_variable_types` still rejects redundant local type
annotations, so do not introduce them for shorthand. Run
`fvm dart format lib test` and `fvm flutter analyze` after edits.
