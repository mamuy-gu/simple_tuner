import 'package:equatable/equatable.dart';

/// Explicit value for a `copyWith` argument.
///
/// An omitted argument keeps the current value, `.clear` clears it.
final class Nullable<T> extends Equatable {
  const new(this.value);

  /// Clears a nullable field in `copyWith`.
  static const clear = Nullable<Never>(null);

  /// Explicit value; `null` clears the field.
  final T? value;

  @override
  List<Object?> get props => [value];
}
