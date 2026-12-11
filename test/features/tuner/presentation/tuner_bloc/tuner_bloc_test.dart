import 'dart:async';
import 'dart:math' as math;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/core/music/note_mapper.dart';
import 'package:simple_tuner/features/tuner/data/audio_input_service.dart';
import 'package:simple_tuner/features/tuner/data/pitch_analyzer_base.dart';
import 'package:simple_tuner/features/tuner/domain/tuning_preset.dart';
import 'package:simple_tuner/features/tuner/presentation/tuner_bloc/tuner_bloc.dart';
import 'package:simple_tuner/features/tuner/presentation/tuner_bloc/tuner_event.dart';
import 'package:simple_tuner/features/tuner/presentation/tuner_bloc/tuner_state.dart';

final _guitar = kTuningPresets.firstWhere(
  (preset) => preset.id == .guitarStandard,
);

PitchReading _reading(double hz) => NoteMapper.fromFrequency(hz)!;

double _shifted(
  double hz,
  double cents,
) => hz * math.pow(2, cents / 1200).toDouble();

void main() {
  late _FakeAudioSource audio;
  late _FakePitchAnalyzer analyzer;

  setUp(() {
    audio = _FakeAudioSource();
    analyzer = _FakePitchAnalyzer();
  });

  tearDown(() async {
    await audio.dispose();
  });

  group('start', () {
    blocTest<TunerBloc, TunerState>(
      'starts audio and the analyzer',
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerStarted()),
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'isStarting',
          isTrue,
        ),
        isA<TunerListening>(),
      ],
      verify: (_) {
        expect(audio.startCalls, 1);
        expect(analyzer.startCalls, 1);
      },
    );

    final restartAnalyzers = <_FakePitchAnalyzer>[];
    blocTest<TunerBloc, TunerState>(
      'creates a fresh analyzer after stopping',
      build: () => TunerBloc(
        audio: audio,
        createAnalyzer: () {
          final analyzer = _FakePitchAnalyzer();
          restartAnalyzers.add(analyzer);
          return analyzer;
        },
      ),
      act: (bloc) async {
        bloc.add(const TunerStarted());
        await pumpEventQueue();
        bloc.add(const TunerStopped());
        await pumpEventQueue();
        bloc.add(const TunerStarted());
      },
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'first start',
          isTrue,
        ),
        isA<TunerListening>(),
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'stopped',
          isFalse,
        ),
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'second start',
          isTrue,
        ),
        isA<TunerListening>(),
      ],
      verify: (_) {
        expect(restartAnalyzers, hasLength(2));
        expect(restartAnalyzers.first.startCalls, 1);
        expect(restartAnalyzers.last.startCalls, 1);
      },
    );

    blocTest<TunerBloc, TunerState>(
      'emits permission denied',
      build: () {
        audio.permission = .denied;
        return TunerBloc(audio: audio, createAnalyzer: () => analyzer);
      },
      act: (bloc) => bloc.add(const TunerStarted()),
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'isStarting',
          isTrue,
        ),
        isA<TunerPermissionDenied>().having(
          (state) => state.permanentlyDenied,
          'permanentlyDenied',
          isFalse,
        ),
      ],
      verify: (_) {
        expect(audio.startCalls, 0);
      },
    );

    blocTest<TunerBloc, TunerState>(
      'marks permanently denied permission',
      build: () {
        audio.permission = .permanentlyDenied;
        return TunerBloc(audio: audio, createAnalyzer: () => analyzer);
      },
      act: (bloc) => bloc.add(const TunerStarted()),
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'isStarting',
          isTrue,
        ),
        isA<TunerPermissionDenied>().having(
          (state) => state.permanentlyDenied,
          'permanentlyDenied',
          isTrue,
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'maps a start exception to an error state',
      build: () {
        audio.startError = const AudioInputException('boom');
        return TunerBloc(audio: audio, createAnalyzer: () => analyzer);
      },
      act: (bloc) => bloc.add(const TunerStarted()),
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'isStarting',
          isTrue,
        ),
        isA<TunerError>().having(
          (state) => state.message,
          'message',
          'Не удалось запустить микрофон',
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'maps a permission exception to permission denied',
      build: () {
        audio.startError = const AudioInputException(
          'denied',
          permissionDenied: true,
          permanentlyDenied: true,
        );
        return TunerBloc(audio: audio, createAnalyzer: () => analyzer);
      },
      act: (bloc) => bloc.add(const TunerStarted()),
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'isStarting',
          isTrue,
        ),
        isA<TunerPermissionDenied>().having(
          (state) => state.permanentlyDenied,
          'permanentlyDenied',
          isTrue,
        ),
      ],
    );
  });

  group('stop', () {
    blocTest<TunerBloc, TunerState>(
      'returns to the initial state and stops audio',
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) async {
        bloc.add(const TunerStarted());
        await pumpEventQueue();
        bloc.add(const TunerStopped());
      },
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'isStarting',
          isTrue,
        ),
        isA<TunerListening>(),
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'isStarting',
          isFalse,
        ),
      ],
      verify: (_) {
        expect(audio.stopCalls, greaterThanOrEqualTo(1));
      },
    );
  });

  group('preset and string selection', () {
    blocTest<TunerBloc, TunerState>(
      'selects a preset before listening',
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerPresetSelected(.guitarStandard)),
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.preset.id,
          'preset',
          TuningId.guitarStandard,
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'keeps listening when the preset changes',
      seed: () => TunerListening(preset: kTuningPresets.first),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerPresetSelected(.guitarStandard)),
      expect: () => [
        isA<TunerListening>().having(
          (state) => state.preset.id,
          'preset',
          TuningId.guitarStandard,
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'selects a string manually',
      seed: () => TunerListening(preset: _guitar),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerStringSelected(2)),
      expect: () => [
        isA<TunerListening>().having(
          (state) => state.selectedStringIndex,
          'selectedStringIndex',
          2,
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'returns to automatic matching',
      seed: () => TunerListening(preset: _guitar, selectedStringIndex: 2),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerStringSelected(null)),
      expect: () => [
        isA<TunerListening>().having(
          (state) => state.selectedStringIndex,
          'selectedStringIndex',
          isNull,
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'ignores an invalid string index',
      seed: () => TunerListening(preset: _guitar),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerStringSelected(9)),
      expect: () => [],
    );
  });

  group('pitch updates', () {
    blocTest<TunerBloc, TunerState>(
      'matches the closest open string',
      seed: () => TunerListening(preset: _guitar),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(TunerPitchUpdated(_reading(110))),
      expect: () => [
        isA<TunerListening>()
            .having((state) => state.activeStringIndex, 'activeStringIndex', 1)
            .having((state) => state.activeStringLabel, 'label', 'A2'),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'smooths cents with an exponential moving average',
      seed: () => TunerListening(preset: _guitar),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) {
        bloc
          ..add(TunerPitchUpdated(_reading(82.40689)))
          ..add(TunerPitchUpdated(_reading(_shifted(82.40689, 25))));
      },
      expect: () => [
        isA<TunerListening>().having(
          (state) => state.smoothedCents,
          'first cents',
          closeTo(0, 0.1),
        ),
        isA<TunerListening>().having(
          (state) => state.smoothedCents,
          'smoothed cents',
          closeTo(6.25, 0.1),
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'measures against a manually selected string',
      seed: () => TunerListening(preset: _guitar, selectedStringIndex: 0),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(TunerPitchUpdated(_reading(110))),
      expect: () => [
        isA<TunerListening>()
            .having((state) => state.activeStringIndex, 'activeStringIndex', 0)
            .having((state) => state.smoothedCents, 'cents', closeTo(500, 1)),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'clears the reading on silence',
      seed: () => TunerListening(preset: _guitar),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) {
        bloc
          ..add(TunerPitchUpdated(_reading(110)))
          ..add(const TunerPitchUpdated(null));
      },
      expect: () => [
        isA<TunerListening>().having(
          (state) => state.reading,
          'reading',
          isNotNull,
        ),
        isA<TunerListening>()
            .having((state) => state.reading, 'reading', isNull)
            .having((state) => state.smoothedCents, 'cents', isNull)
            .having((state) => state.activeStringIndex, 'activeStringIndex', isNull),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'ignores readings while not listening',
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(TunerPitchUpdated(_reading(440))),
      expect: () => [],
    );

    blocTest<TunerBloc, TunerState>(
      'emits an error when the analyzer stream fails',
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) async {
        bloc.add(const TunerStarted());
        await pumpEventQueue();
        analyzer.fail(StateError('boom'));
        await pumpEventQueue();
      },
      expect: () => [
        isA<TunerInitial>().having(
          (state) => state.isStarting,
          'isStarting',
          isTrue,
        ),
        isA<TunerListening>(),
        isA<TunerError>().having(
          (state) => state.message,
          'message',
          'Ошибка аудиопотока',
        ),
      ],
    );
  });
}

final class _FakeAudioSource implements TunerAudioSource {
  MicrophonePermission permission = .granted;
  AudioInputException? startError;
  bool started = false;
  int startCalls = 0;
  int stopCalls = 0;

  final _frames = StreamController<AudioFrame>.broadcast();

  @override
  Stream<AudioFrame> get frames => _frames.stream;

  @override
  Future<MicrophonePermission> requestPermission() async => permission;

  @override
  Future<void> start() async {
    startCalls++;
    final error = startError;
    if (error != null) {
      throw error;
    }
    started = true;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    started = false;
  }

  Future<void> dispose() async {
    await _frames.close();
  }
}

final class _FakePitchAnalyzer implements PitchAnalyzer {
  final _readings = StreamController<PitchReading?>.broadcast();
  bool started = false;
  int startCalls = 0;

  @override
  Stream<PitchReading?> get readings => _readings.stream;

  @override
  Future<void> start() async {
    startCalls++;
    started = true;
  }

  @override
  void add(AudioFrame frame) {}

  @override
  Future<void> dispose() async {
    started = false;
    await _readings.close();
  }

  void fail(Object error) => _readings.addError(error);
}
