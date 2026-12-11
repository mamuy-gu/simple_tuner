---
name: flutter-bloc-architecture
description: >-
  Architecture standards for flutter_bloc features: state design, layer
  boundaries, provider lifecycle, event concurrency and bloc_test coverage. Use
  when designing a new feature, choosing between a single state and sealed
  states, reviewing BLoC code, or writing BLoC tests.
metadata:
  source: local
---

# Flutter BLoC architecture

This skill covers structure, state design, lifecycle and testing. It does not
redefine event or state names: follow the naming and lint conventions of the
project. For API usage and disposal rules see `bloc-cubit`. For widget-level
subscriptions and rebuild scoping see `flutter-bloc-ui-performance`; for class
member order see `dart-class-member-order`.

## State shape

Choose **one state class with a status enum and `copyWith`** when:

- several independent parts of the screen update separately;
- a form or a list must survive a refresh or an error;
- old data stays visible while new data loads.

Choose **sealed subclasses** when:

- only one branch can be true at a time;
- branches carry different data;
- the UI replaces whole sections instead of updating fields.

Both approaches are valid. Pick one per feature and do not mix them just to
avoid a migration.

```dart
enum CatalogStatus { initial, loading, success, failure }

final class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.initial,
    this.items = const [],
    this.query = '',
    this.error,
  });

  final CatalogStatus status;
  final List<Item> items;
  final String query;
  final String? error;

  CatalogState copyWith({
    CatalogStatus? status,
    List<Item>? items,
    String? query,
    String? error,
  }) => CatalogState(
    status: status ?? this.status,
    items: items ?? this.items,
    query: query ?? this.query,
    error: error ?? this.error,
  );

  @override
  List<Object?> get props => [status, items, query, error];
}
```

Rules that apply to both shapes:

- Every field is `final`. All state and event classes implement `Equatable` or
  use `freezed`, so identical emissions are suppressed and tests stay stable.
- State holds data only. Do not put `BuildContext`, controllers, subscriptions,
  callbacks or streams into state.
- Cheap derived getters are fine. Move expensive calculations to the domain
  layer or the bloc.
- Store large collections with frequent item updates as `Map<Id, Item>` plus
  an ordered `List<Id>`. A flat `List` is fine for small or read-only lists.
- Keep user-facing localization out of domain models when the app has several
  locales. Store an error code or a typed failure and format it in the UI. A
  ready-made message is acceptable for a single-locale app.

## Boundaries

- A bloc or cubit maps inputs to states. Network, database, cache and DTO
  mapping belong to repositories, services and use cases.
- Inject dependencies through the constructor. Never create services inside a
  bloc or reach for a service locator in its methods.
- A bloc must not know about another bloc. Share a reactive repository or
  coordinate the two in the UI with `BlocListener`.
- Never pass `BuildContext` to a bloc, cubit, event or state. Navigation,
  snackbars and dialogs are UI responsibilities.
- Public API: a `Bloc` accepts events through `add(event)` only. A `Cubit`
  exposes `void` methods, and callers read the result from `state`. Do not add
  public helper methods to a bloc.
- Keep one bloc per feature responsibility. A bloc that owns the whole app is
  harder to test and impossible to dispose with a screen.
- A bloc may own timers and subscriptions, but it must cancel them in
  `close()`.
- Do not over-layer a small feature. Pure input-to-domain calculations may stay
  in the bloc, and an event handler may call an injected service. Data access
  and DTO mapping still belong outside the bloc.

## Lifecycle

- Global blocs such as authentication, theme and locale live above
  `MaterialApp` in a `MultiBlocProvider`.
- Screen, modal and form blocs are created where that route or screen is built,
  so `BlocProvider` closes them when the screen leaves the tree.
- A bloc created manually is closed manually. A bloc owned by `BlocProvider` is
  never closed by the widget.
- Use `BlocBuilder` for rendering, `BlocListener` for one-shot side effects,
  `BlocConsumer` only when both are needed, and `BlocSelector` when a single
  field drives the rebuild.
- Narrow rebuilds and listeners with `buildWhen` and `listenWhen` instead of
  splitting one state into several blocs.
- Do not encode navigation or snackbars as permanent state flags. Use
  `BlocListener` for one-shot effects. If a flag is unavoidable, reset it after
  handling.

## Concurrency

By default event handlers can run concurrently. Async handlers for start, stop,
submit or navigation can interleave and produce stale states.

- If a feature has only one or two guarded operations, a synchronous boolean
  guard set before the first `await` is enough.
- Add `bloc_concurrency` when ordering or de-duplication matters:
  - `restartable()` for search and autocomplete;
  - `droppable()` for submit buttons and pagination;
  - `sequential()` for an ordered queue;
  - `concurrent()` when handlers are independent.
- Do not silently drop a user action that the UI presented as available. Disable
  the control or show a pending state instead.

```dart
on<SearchChanged>(_onSearchChanged, transformer: restartable());
on<FormSubmitted>(_onFormSubmitted, transformer: droppable());
```

`bloc_concurrency` is a separate dependency. Add it when a feature needs a
transformer, not pre-emptively.

## Testing

Test every bloc and cubit with `blocTest` from `bloc_test`.

- Cover the full emission chain, including intermediate loading and error
  states. Do not assert only the final state.
- Use `isA<StateType>().having(...)` to verify the fields that matter.
- Cover validation, empty results, cancellation, permission failures, timeouts
  and stream errors.
- Verify side effects: service calls, call counts and "no call" cases.
- Prefer hand-written fakes or stubs for small interfaces. They are explicit and
  need no code generation. Use a mocking package only when the dependency has a
  large surface and interaction verification is central to the test.
- Test `copyWith` and state equality when they are custom. Missing props cause
  duplicate emissions and flaky UI.
- Use `seed` to start from an existing state, `wait` for debounce or timers, and
  `act` for multi-step flows.
- Do not test private methods. Drive behavior through events or public cubit
  methods.

```dart
blocTest<LoginBloc, LoginState>(
  'emits loading and success for valid credentials',
  build: () => LoginBloc(auth: fakeAuth),
  act: (bloc) => bloc.add(
    const LoginSubmitted(email: 'user@example.com', password: 'secret'),
  ),
  expect: () => [
    isA<LoginState>().having((state) => state.status, 'status', LoginStatus.loading),
    isA<LoginState>().having((state) => state.status, 'status', LoginStatus.success),
  ],
  verify: (_) {
    expect(fakeAuth.loginCalls, 1);
  },
);
```

## Review checklist

- [ ] State shape matches the screen: one mutable state or mutually exclusive
      sealed states.
- [ ] All fields are `final` and equality includes every field.
- [ ] No `BuildContext`, controllers or subscriptions in state.
- [ ] I/O lives outside the bloc; dependencies are injected.
- [ ] No bloc references another bloc.
- [ ] Provider scope and `close()` ownership are correct.
- [ ] Async handlers use guards or concurrency transformers intentionally.
- [ ] Tests cover loading, success, failure and side effects.
- [ ] Names follow the project's Bloc conventions.
