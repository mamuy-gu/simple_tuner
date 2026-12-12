import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/core/music/note_mapper.dart';
import 'package:simple_tuner/core/nullable.dart';
import 'package:simple_tuner/features/tuner/domain/tuning_preset.dart';
import 'package:simple_tuner/features/tuner/presentation/tuner_bloc/tuner_state.dart';

void main() {
  final base = TunerState(
    preset: kTuningPresets.first,
    reading: const PitchReading(
      frequency: 440,
      midiNote: 69,
      cents: 0,
      targetFrequency: 440,
    ),
    smoothedCents: 0,
    activeStringIndex: 2,
  );

  test('keeps nullable fields when the argument is omitted', () {
    final next = base.copyWith(status: .listening);

    expect(next.status, TunerStatus.listening);
    expect(next.reading, base.reading);
    expect(next.smoothedCents, 0);
    expect(next.activeStringIndex, 2);
  });

  test('clears nullable fields passed as .clear', () {
    final next = base.copyWith(
      errorMessage: .clear,
      reading: .clear,
      smoothedCents: .clear,
      activeStringIndex: .clear,
    );

    expect(next.errorMessage, isNull);
    expect(next.reading, isNull);
    expect(next.smoothedCents, isNull);
    expect(next.activeStringIndex, isNull);
  });

  test('stores explicit nullable values, including null', () {
    final cleared = base.copyWith(selectedStringIndex: const Nullable(null));
    final selected = base.copyWith(selectedStringIndex: const Nullable(3));

    expect(cleared.selectedStringIndex, isNull);
    expect(selected.selectedStringIndex, 3);
  });
}
