import 'dart:async';

import 'package:equatable/equatable.dart';

/// Makes `toString()` of Equatable values readable in test output.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  EquatableConfig.stringify = true;
  await testMain();
}
