import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/music/note_mapper.dart';
import '../../../../core/nullable.dart';
import '../../data/audio_input_service.dart';
import '../../data/pitch_analyzer_base.dart';
import '../../domain/tuning_preset.dart';
import 'tuner_event.dart';
import 'tuner_state.dart';

/// Coordinates permissions, audio capture, pitch analysis and string matching.
///
/// The app adds [TunerStarted] when the BLoC is created and keeps listening
/// until [close]. Creates a fresh pitch analyzer for every listening session,
/// because [PitchAnalyzer.dispose] closes its readings stream permanently.
final class TunerBloc extends Bloc<TunerEvent, TunerState> {
  new({
    required this._audio,
    required this._createAnalyzer,
    TuningPreset? initialPreset,
  }) : super(TunerState(preset: initialPreset ?? kTuningPresets.first)) {
    on<TunerStarted>(_onStart);
    on<TunerPresetSelected>(_onTunerPresetSelected);
    on<TunerStringSelected>(_onTunerStringSelected);
    on<TunerNoiseSuppressionToggled>(_onNoiseSuppressionToggled);
    on<TunerPitchUpdated>(_onTunerPitchUpdated);
    on<_TunerFailed>(_onFailed);
  }

  final TunerAudioSource _audio;
  final PitchAnalyzer Function() _createAnalyzer;

  /// Exponential moving average factor for the cents value.
  ///
  /// Readings arrive about eleven times a second, so 0.5 settles the needle in
  /// roughly 200 ms while still damping single-frame jitter.
  static const _centsSmoothingFactor = 0.5;

  /// Consecutive silent frames before the reading is cleared.
  ///
  /// A single missed frame at the default frame size lasts under 100 ms and is
  /// imperceptible, while dropping the reading on every miss makes the needle
  /// flicker and restarts smoothing.
  static const _missesBeforeSilence = 2;

  PitchAnalyzer? _analyzer;
  StreamSubscription<AudioFrame>? _frameSubscription;
  StreamSubscription<PitchReading?>? _readingSubscription;

  double? _smoothedCents;
  int? _lastSmoothingKey;
  var _consecutiveMisses = 0;
  var _isStarting = false;
  var _isChangingNoiseSuppression = false;

  Future<void> _onStart(
    TunerStarted event,
    Emitter<TunerState> emit,
  ) async {
    if (_isStarting || state.isListening) {
      return;
    }

    _isStarting = true;
    final base = state;
    emit(
      base.copyWith(
        status: .starting,
        errorMessage: .clear,
      ),
    );

    try {
      await _audio.setNoiseSuppression(base.noiseSuppressionEnabled);
      final permission = await _audio.requestPermission();
      if (permission != .granted) {
        emit(
          base.copyWith(
            status: .permissionDenied,
            permanentlyDenied: permission == .permanentlyDenied,
          ),
        );
        return;
      }

      final analyzer = _createAnalyzer();
      _analyzer = analyzer;
      await analyzer.start();
      _readingSubscription = analyzer.readings.listen(
        (reading) => add(TunerPitchUpdated(reading)),
        onError: _onStreamError,
      );
      _frameSubscription = _audio.frames.listen(
        analyzer.add,
        onError: _onStreamError,
        cancelOnError: false,
      );
      await _audio.start();

      _resetSmoothing();
      emit(
        base.copyWith(
          status: .listening,
          permanentlyDenied: false,
          errorMessage: .clear,
          reading: .clear,
          smoothedCents: .clear,
          activeStringIndex: .clear,
        ),
      );
    } on AudioInputException catch (error) {
      await _teardown();
      if (error.permissionDenied) {
        emit(
          base.copyWith(
            status: .permissionDenied,
            permanentlyDenied: error.permanentlyDenied,
          ),
        );
      } else {
        emit(
          base.copyWith(
            status: .error,
            errorMessage: const Nullable('Не удалось запустить микрофон'),
          ),
        );
      }
    } on Object {
      await _teardown();
      emit(
        base.copyWith(
          status: .error,
          errorMessage: const Nullable('Не удалось запустить микрофон'),
        ),
      );
    } finally {
      _isStarting = false;
    }
  }

  void _onTunerPresetSelected(
    TunerPresetSelected event,
    Emitter<TunerState> emit,
  ) {
    if (_isStarting) {
      return;
    }

    final preset = kTuningPresets.firstWhere(
      (candidate) => candidate.id == event.presetId,
      orElse: () => state.preset,
    );
    if (preset.id == state.preset.id) {
      return;
    }

    _resetSmoothing();
    emit(
      state.copyWith(
        preset: preset,
        reading: .clear,
        smoothedCents: .clear,
        activeStringIndex: .clear,
      ),
    );
  }

  void _onTunerStringSelected(
    TunerStringSelected event,
    Emitter<TunerState> emit,
  ) {
    if (_isStarting) {
      return;
    }

    final index = event.index;
    final openStrings = state.preset.openStrings;
    if (index != null && (index < 0 || index >= openStrings.length)) {
      return;
    }

    _resetSmoothing();
    emit(
      state.copyWith(
        selectedStringIndex: Nullable(index),
        reading: .clear,
        smoothedCents: .clear,
        activeStringIndex: .clear,
      ),
    );
  }

  Future<void> _onNoiseSuppressionToggled(
    TunerNoiseSuppressionToggled event,
    Emitter<TunerState> emit,
  ) async {
    if (_isStarting || _isChangingNoiseSuppression || state.noiseSuppressionEnabled == event.enabled) {
      return;
    }

    _isChangingNoiseSuppression = true;
    _resetSmoothing();
    emit(
      state.copyWith(
        noiseSuppressionEnabled: event.enabled,
        reading: .clear,
        smoothedCents: .clear,
        activeStringIndex: .clear,
      ),
    );

    try {
      await _audio.setNoiseSuppression(event.enabled);
    } on Object {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: .error,
          noiseSuppressionEnabled: event.enabled,
          errorMessage: const Nullable('Не удалось переключить шумоподавление'),
        ),
      );
      await _teardown();
    } finally {
      _isChangingNoiseSuppression = false;
    }
  }

  void _onTunerPitchUpdated(
    TunerPitchUpdated event,
    Emitter<TunerState> emit,
  ) {
    final current = state;
    if (!current.isListening) {
      return;
    }

    final reading = event.reading;
    if (reading == null) {
      _consecutiveMisses++;
      if (_consecutiveMisses < _missesBeforeSilence) {
        return;
      }
      _resetSmoothing();
      emit(
        current.copyWith(
          reading: .clear,
          smoothedCents: .clear,
          activeStringIndex: .clear,
        ),
      );
      return;
    }

    _consecutiveMisses = 0;
    final activeStringIndex = _resolveStringIndex(current, reading);
    final targetMidi = activeStringIndex == null ? reading.midiNote : current.preset.openStrings[activeStringIndex];
    final targetCents = NoteMapper.centsOffset(reading.frequency, targetMidi);

    final smoothingKey = activeStringIndex ?? reading.midiNote;
    if (_lastSmoothingKey != smoothingKey) {
      _smoothedCents = null;
      _lastSmoothingKey = smoothingKey;
    }

    final previous = _smoothedCents;
    final smoothed = previous == null ? targetCents : previous + (targetCents - previous) * _centsSmoothingFactor;
    _smoothedCents = smoothed;

    emit(
      current.copyWith(
        reading: Nullable(reading),
        smoothedCents: Nullable(smoothed),
        activeStringIndex: Nullable(activeStringIndex),
      ),
    );
  }

  /// Drops smoothing and dropout state after a fresh start or target change.
  void _resetSmoothing() {
    _smoothedCents = null;
    _lastSmoothingKey = null;
    _consecutiveMisses = 0;
  }

  int? _resolveStringIndex(
    TunerState current,
    PitchReading reading,
  ) {
    final openStrings = current.preset.openStrings;
    if (openStrings.isEmpty) {
      return null;
    }

    final selected = current.selectedStringIndex;
    if (selected != null) {
      return selected;
    }

    var bestIndex = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < openStrings.length; i++) {
      final distance = NoteMapper.centsOffset(
        reading.frequency,
        openStrings[i],
      ).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  void _onStreamError(
    Object error,
    StackTrace stackTrace,
  ) {
    if (!state.isListening) {
      return;
    }
    add(const _TunerFailed('Ошибка аудиопотока'));
  }

  Future<void> _onFailed(
    _TunerFailed event,
    Emitter<TunerState> emit,
  ) async {
    final current = state;
    if (!current.isListening) {
      return;
    }

    await _teardown();
    emit(
      current.copyWith(
        status: .error,
        errorMessage: Nullable(event.message),
        reading: .clear,
        smoothedCents: .clear,
        activeStringIndex: .clear,
      ),
    );
  }

  Future<void> _teardown() async {
    await _frameSubscription?.cancel();
    _frameSubscription = null;
    await _readingSubscription?.cancel();
    _readingSubscription = null;
    _resetSmoothing();
    final analyzer = _analyzer;
    _analyzer = null;

    try {
      await _audio.stop();
    } finally {
      await analyzer?.dispose();
    }
  }

  @override
  Future<void> close() async {
    await _teardown();
    return super.close();
  }
}

final class _TunerFailed extends TunerEvent {
  const new(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
