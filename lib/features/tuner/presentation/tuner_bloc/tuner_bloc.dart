import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/music/note_mapper.dart';
import '../../data/audio_input_service.dart';
import '../../data/pitch_analyzer_base.dart';
import '../../domain/tuning_preset.dart';
import 'tuner_event.dart';
import 'tuner_state.dart';

/// Coordinates permissions, audio capture, pitch analysis and string matching.
///
/// Creates a fresh pitch analyzer for every listening session, because
/// [PitchAnalyzer.dispose] closes its readings stream permanently.
final class TunerBloc extends Bloc<TunerEvent, TunerState> {
  new({
    required this._audio,
    required this._createAnalyzer,
    TuningPreset? initialPreset,
  }) : super(TunerInitial(preset: initialPreset ?? kTuningPresets.first)) {
    on<TunerStarted>(_onStart);
    on<TunerStopped>(_onStop);
    on<TunerPresetSelected>(_onTunerPresetSelected);
    on<TunerStringSelected>(_onTunerStringSelected);
    on<TunerPitchUpdated>(_onTunerPitchUpdated);
    on<_TunerFailed>(_onFailed);
  }

  final TunerAudioSource _audio;
  final PitchAnalyzer Function() _createAnalyzer;

  /// Exponential moving average factor for the cents value.
  static const _centsSmoothingFactor = 0.25;

  PitchAnalyzer? _analyzer;
  StreamSubscription<AudioFrame>? _frameSubscription;
  StreamSubscription<PitchReading?>? _readingSubscription;

  double? _smoothedCents;
  int? _lastSmoothingKey;
  var _isStarting = false;

  Future<void> _onStart(
    TunerStarted event,
    Emitter<TunerState> emit,
  ) async {
    if (_isStarting || state is TunerListening) {
      return;
    }

    _isStarting = true;
    final preset = state.preset;
    final selectedStringIndex = state.selectedStringIndex;
    emit(
      TunerInitial(
        preset: preset,
        selectedStringIndex: selectedStringIndex,
        isStarting: true,
      ),
    );

    try {
      final permission = await _audio.requestPermission();
      if (permission != .granted) {
        emit(
          TunerPermissionDenied(
            preset: preset,
            selectedStringIndex: selectedStringIndex,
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

      _smoothedCents = null;
      _lastSmoothingKey = null;
      emit(
        TunerListening(
          preset: preset,
          selectedStringIndex: selectedStringIndex,
        ),
      );
    } on AudioInputException catch (error) {
      await _teardown();
      if (error.permissionDenied) {
        emit(
          TunerPermissionDenied(
            preset: preset,
            selectedStringIndex: selectedStringIndex,
            permanentlyDenied: error.permanentlyDenied,
          ),
        );
      } else {
        emit(
          TunerError(
            preset: preset,
            selectedStringIndex: selectedStringIndex,
            message: 'Не удалось запустить микрофон',
          ),
        );
      }
    } on Object {
      await _teardown();
      emit(
        TunerError(
          preset: preset,
          selectedStringIndex: selectedStringIndex,
          message: 'Не удалось запустить микрофон',
        ),
      );
    } finally {
      _isStarting = false;
    }
  }

  Future<void> _onStop(
    TunerStopped event,
    Emitter<TunerState> emit,
  ) async {
    if (_isStarting || state is! TunerListening) {
      return;
    }

    final current = state;
    await _teardown();
    emit(
      TunerInitial(
        preset: current.preset,
        selectedStringIndex: current.selectedStringIndex,
      ),
    );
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

    _smoothedCents = null;
    _lastSmoothingKey = null;
    emit(_stateWithPreset(state, preset));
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

    _smoothedCents = null;
    _lastSmoothingKey = null;
    emit(_stateWithString(state, index));
  }

  void _onTunerPitchUpdated(
    TunerPitchUpdated event,
    Emitter<TunerState> emit,
  ) {
    final current = state;
    if (current is! TunerListening) {
      return;
    }

    final reading = event.reading;
    if (reading == null) {
      _smoothedCents = null;
      _lastSmoothingKey = null;
      emit(
        TunerListening(
          preset: current.preset,
          selectedStringIndex: current.selectedStringIndex,
        ),
      );
      return;
    }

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
      TunerListening(
        preset: current.preset,
        selectedStringIndex: current.selectedStringIndex,
        reading: reading,
        smoothedCents: smoothed,
        activeStringIndex: activeStringIndex,
      ),
    );
  }

  int? _resolveStringIndex(
    TunerListening current,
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
    if (state is! TunerListening) {
      return;
    }
    add(const _TunerFailed('Ошибка аудиопотока'));
  }

  Future<void> _onFailed(
    _TunerFailed event,
    Emitter<TunerState> emit,
  ) async {
    final current = state;
    if (current is! TunerListening) {
      return;
    }

    await _teardown();
    emit(
      TunerError(
        preset: current.preset,
        selectedStringIndex: current.selectedStringIndex,
        message: event.message,
      ),
    );
  }

  Future<void> _teardown() async {
    await _frameSubscription?.cancel();
    _frameSubscription = null;
    await _readingSubscription?.cancel();
    _readingSubscription = null;
    _smoothedCents = null;
    _lastSmoothingKey = null;
    final analyzer = _analyzer;
    _analyzer = null;

    try {
      await _audio.stop();
    } finally {
      await analyzer?.dispose();
    }
  }

  TunerState _stateWithPreset(
    TunerState current,
    TuningPreset preset,
  ) => switch (current) {
    TunerInitial(isStarting: final isStarting) => TunerInitial(
      preset: preset,
      isStarting: isStarting,
    ),
    TunerPermissionDenied(permanentlyDenied: final permanentlyDenied) => TunerPermissionDenied(
      preset: preset,
      permanentlyDenied: permanentlyDenied,
    ),
    TunerError(message: final message) => TunerError(
      preset: preset,
      message: message,
    ),
    TunerListening() => TunerListening(preset: preset),
  };

  TunerState _stateWithString(
    TunerState current,
    int? index,
  ) => switch (current) {
    TunerInitial(isStarting: final isStarting) => TunerInitial(
      preset: current.preset,
      selectedStringIndex: index,
      isStarting: isStarting,
    ),
    TunerPermissionDenied(permanentlyDenied: final permanentlyDenied) => TunerPermissionDenied(
      preset: current.preset,
      selectedStringIndex: index,
      permanentlyDenied: permanentlyDenied,
    ),
    TunerError(message: final message) => TunerError(
      preset: current.preset,
      selectedStringIndex: index,
      message: message,
    ),
    TunerListening() => TunerListening(
      preset: current.preset,
      selectedStringIndex: index,
    ),
  };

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
