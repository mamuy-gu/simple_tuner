import 'package:equatable/equatable.dart';

import '../../../../core/music/note_mapper.dart';
import '../../../../core/nullable.dart';
import '../../domain/tuning_preset.dart';

/// Phase of the tuner.
enum TunerStatus {
  /// Microphone startup has not begun yet.
  initial,

  /// Microphone and analyzer are starting.
  starting,

  /// Microphone is running and readings are arriving.
  listening,

  /// The user denied microphone access.
  permissionDenied,

  /// Audio capture or pitch analysis failed.
  error,
}

/// UI state of the tuner screen.
final class TunerState extends Equatable {
  const new({
    required this.preset,
    this.status = .initial,
    this.selectedStringIndex,
    this.noiseSuppressionEnabled = false,
    this.permanentlyDenied = false,
    this.errorMessage,
    this.reading,
    this.smoothedCents,
    this.activeStringIndex,
  });

  /// Active tuning preset.
  final TuningPreset preset;

  /// Current phase of the tuner.
  final TunerStatus status;

  /// Manual string selection; `null` means automatic matching.
  final int? selectedStringIndex;

  /// Whether platform noise suppression is enabled.
  final bool noiseSuppressionEnabled;

  /// Whether the user must enable access in the system settings.
  final bool permanentlyDenied;

  /// Russian message for [TunerStatus.error].
  final String? errorMessage;

  /// Latest raw reading, `null` when the input is silent.
  final PitchReading? reading;

  /// Smoothed deviation from the active target in cents.
  final double? smoothedCents;

  /// String the gauge is tuning, or `null` in chromatic mode.
  final int? activeStringIndex;

  /// Whether the microphone is being started.
  bool get isStarting => status == .starting;

  /// Whether readings are arriving.
  bool get isListening => status == .listening;

  /// Whether the smoothed deviation is inside the in-tune window.
  bool get isInTune {
    final cents = smoothedCents;
    return isListening && cents != null && cents.abs() <= kInTuneCents;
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
    preset.id,
    status,
    selectedStringIndex,
    noiseSuppressionEnabled,
    permanentlyDenied,
    errorMessage,
    reading,
    smoothedCents,
    activeStringIndex,
  ];

  /// Returns a copy with the given fields replaced.
  ///
  /// Nullable fields take a [Nullable] so that `.clear` clears them while an
  /// omitted argument keeps the current value.
  TunerState copyWith({
    TuningPreset? preset,
    TunerStatus? status,
    Nullable<int>? selectedStringIndex,
    bool? noiseSuppressionEnabled,
    bool? permanentlyDenied,
    Nullable<String>? errorMessage,
    Nullable<PitchReading>? reading,
    Nullable<double>? smoothedCents,
    Nullable<int>? activeStringIndex,
  }) => TunerState(
    preset: preset ?? this.preset,
    status: status ?? this.status,
    selectedStringIndex: selectedStringIndex == null ? this.selectedStringIndex : selectedStringIndex.value,
    noiseSuppressionEnabled: noiseSuppressionEnabled ?? this.noiseSuppressionEnabled,
    permanentlyDenied: permanentlyDenied ?? this.permanentlyDenied,
    errorMessage: errorMessage == null ? this.errorMessage : errorMessage.value,
    reading: reading == null ? this.reading : reading.value,
    smoothedCents: smoothedCents == null ? this.smoothedCents : smoothedCents.value,
    activeStringIndex: activeStringIndex == null ? this.activeStringIndex : activeStringIndex.value,
  );
}
