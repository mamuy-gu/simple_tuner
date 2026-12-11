import 'package:equatable/equatable.dart';

import '../../../../core/music/note_mapper.dart';
import '../../domain/tuning_preset.dart';

/// Inputs accepted by the tuner BLoC.
abstract class TunerEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Starts the microphone and the pitch analyzer.
final class StartTuner extends TunerEvent {
  const new();
}

/// Stops listening and returns to the idle state.
final class StopTuner extends TunerEvent {
  const new();
}

/// Selects a built-in tuning.
final class SelectPreset extends TunerEvent {
  const new(this.presetId);

  /// Tuning to activate.
  final TuningId presetId;

  @override
  List<Object?> get props => <Object?>[presetId];
}

/// Selects a string manually, or `null` for automatic matching.
final class SelectString extends TunerEvent {
  const new(this.index);

  /// Open string index inside the current preset, `null` means automatic.
  final int? index;

  @override
  List<Object?> get props => <Object?>[index];
}

/// Delivers the latest reading from the pitch analyzer.
final class PitchUpdated extends TunerEvent {
  const new(this.reading);

  /// Latest note, or `null` when the input has no stable pitch.
  final PitchReading? reading;

  @override
  List<Object?> get props => <Object?>[reading];
}
