import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/core/nullable.dart';

void main() {
  test('wraps equal values as equal objects', () {
    expect(const Nullable<int>(1), const Nullable<int>(1));
    expect(const Nullable<int>(null), const Nullable<int>(null));
  });

  test('wraps different values as different objects', () {
    expect(const Nullable<int>(1), isNot(const Nullable<int>(2)));
    expect(const Nullable<int>(null), isNot(const Nullable<int>(1)));
  });

  test('clear wraps null', () {
    expect(Nullable.clear.value, isNull);
  });
}
