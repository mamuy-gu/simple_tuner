import 'package:equatable/equatable.dart';

import '../../../../core/music/note_mapper.dart';
import '../../domain/tuning_preset.dart';

/// Inputs accepted by the tuner BLoC.
abstract class TunerEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => const [];
}

/// Starts the microphone and the pitch analyzer.
///
/// The app adds this event automatically when the BLoC is created and keeps
/// listening until the BLoC is closed.
final class TunerStarted extends TunerEvent {
  const new();
}

/// Selects a built-in tuning.
final class TunerPresetSelected extends TunerEvent {
  const new(this.presetId);

  /// Tuning to activate.
  final TuningId presetId;

  @override
  List<Object?> get props => [presetId];
}

/// Selects a string manually, or `null` for automatic matching.
final class TunerStringSelected extends TunerEvent {
  const new(this.index);

  /// Open string index inside the current preset, `null` means automatic.
  final int? index;

  @override
  List<Object?> get props => [index];
}

/// Delivers the latest reading from the pitch analyzer.
final class TunerPitchUpdated extends TunerEvent {
  const new(this.reading);

  /// Latest note, or `null` when the input has no stable pitch.
  final PitchReading? reading;

  @override
  List<Object?> get props => [reading];
}

/// Enables or disables platform noise suppression.
final class TunerNoiseSuppressionToggled extends TunerEvent {
  const new(this.enabled);

  /// Whether noise suppression should be active.
  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}
