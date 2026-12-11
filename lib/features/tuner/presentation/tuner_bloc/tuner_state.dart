import 'package:equatable/equatable.dart';

import '../../../../core/music/note_mapper.dart';
import '../../domain/tuning_preset.dart';

/// UI state of the tuner screen.
sealed class TunerState extends Equatable {
  const new({
    required this.preset,
    this.selectedStringIndex,
    this.noiseSuppressionEnabled = false,
  });

  /// Active tuning preset.
  final TuningPreset preset;

  /// Manual string selection; `null` means automatic matching.
  final int? selectedStringIndex;

  /// Whether platform noise suppression is enabled.
  final bool noiseSuppressionEnabled;

  @override
  List<Object?> get props => [preset.id, selectedStringIndex, noiseSuppressionEnabled];
}

/// Initial state before automatic microphone startup completes.
final class TunerInitial extends TunerState {
  const new({
    required super.preset,
    super.selectedStringIndex,
    super.noiseSuppressionEnabled,
    this.isStarting = false,
  });

  /// Whether the microphone is being started.
  final bool isStarting;

  @override
  List<Object?> get props => [...super.props, isStarting];
}

/// Microphone access was denied.
final class TunerPermissionDenied extends TunerState {
  const new({
    required super.preset,
    super.selectedStringIndex,
    super.noiseSuppressionEnabled,
    this.permanentlyDenied = false,
  });

  /// Whether the user must enable access in the system settings.
  final bool permanentlyDenied;

  @override
  List<Object?> get props => [...super.props, permanentlyDenied];
}

/// Listening failed because of an audio or analyzer error.
final class TunerError extends TunerState {
  const new({
    required super.preset,
    super.selectedStringIndex,
    super.noiseSuppressionEnabled,
    required this.message,
  });

  /// Russian message ready for the UI.
  final String message;

  @override
  List<Object?> get props => [...super.props, message];
}

/// Microphone is running and readings are arriving.
final class TunerListening extends TunerState {
  const new({
    required super.preset,
    super.selectedStringIndex,
    super.noiseSuppressionEnabled,
    this.reading,
    this.smoothedCents,
    this.activeStringIndex,
  });

  /// Latest raw reading, `null` when the input is silent.
  final PitchReading? reading;

  /// Smoothed deviation from the active target in cents.
  final double? smoothedCents;

  /// String the gauge is tuning, or `null` in chromatic mode.
  final int? activeStringIndex;

  /// Whether the smoothed deviation is inside the in-tune window.
  bool get isInTune {
    final cents = smoothedCents;
    return cents != null && cents.abs() <= kInTuneCents;
  }

  /// Whether the string is chosen automatically.
  bool get isAutoString => selectedStringIndex == null;

  /// SPN label of the active string, if any.
  String? get activeStringLabel {
    final index = activeStringIndex;
    return index == null ? null : preset.stringLabels[index];
  }

  @override
  List<Object?> get props => [
    ...super.props,
    reading,
    smoothedCents,
    activeStringIndex,
  ];
}
