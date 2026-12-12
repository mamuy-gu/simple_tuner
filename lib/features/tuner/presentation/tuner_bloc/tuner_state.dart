import 'package:equatable/equatable.dart';

import '../../../../core/music/note_mapper.dart';
import '../../domain/tuning_preset.dart';

/// Sentinel that lets [TunerState.copyWith] tell "not passed" from `null`.
const _unset = Object();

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
    this.status = TunerStatus.initial,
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
  bool get isStarting => status == TunerStatus.starting;

  /// Whether readings are arriving.
  bool get isListening => status == TunerStatus.listening;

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
  /// Nullable fields use [_unset] so that passing `null` clears them.
  TunerState copyWith({
    TuningPreset? preset,
    TunerStatus? status,
    Object? selectedStringIndex = _unset,
    bool? noiseSuppressionEnabled,
    bool? permanentlyDenied,
    Object? errorMessage = _unset,
    Object? reading = _unset,
    Object? smoothedCents = _unset,
    Object? activeStringIndex = _unset,
  }) => TunerState(
    preset: preset ?? this.preset,
    status: status ?? this.status,
    selectedStringIndex: selectedStringIndex == _unset ? this.selectedStringIndex : selectedStringIndex as int?,
    noiseSuppressionEnabled: noiseSuppressionEnabled ?? this.noiseSuppressionEnabled,
    permanentlyDenied: permanentlyDenied ?? this.permanentlyDenied,
    errorMessage: errorMessage == _unset ? this.errorMessage : errorMessage as String?,
    reading: reading == _unset ? this.reading : reading as PitchReading?,
    smoothedCents: smoothedCents == _unset ? this.smoothedCents : smoothedCents as double?,
    activeStringIndex: activeStringIndex == _unset ? this.activeStringIndex : activeStringIndex as int?,
  );
}
