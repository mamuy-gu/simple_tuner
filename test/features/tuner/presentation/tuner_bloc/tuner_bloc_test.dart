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
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.starting,
        ),
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.listening,
        ),
      ],
      verify: (_) {
        expect(audio.startCalls, 1);
        expect(analyzer.startCalls, 1);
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
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.starting,
        ),
        isA<TunerState>()
            .having((state) => state.status, 'status', TunerStatus.permissionDenied)
            .having((state) => state.permanentlyDenied, 'permanentlyDenied', isFalse),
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
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.starting,
        ),
        isA<TunerState>()
            .having((state) => state.status, 'status', TunerStatus.permissionDenied)
            .having((state) => state.permanentlyDenied, 'permanentlyDenied', isTrue),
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
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.starting,
        ),
        isA<TunerState>()
            .having((state) => state.status, 'status', TunerStatus.error)
            .having((state) => state.errorMessage, 'errorMessage', 'Не удалось запустить микрофон'),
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
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.starting,
        ),
        isA<TunerState>()
            .having((state) => state.status, 'status', TunerStatus.permissionDenied)
            .having((state) => state.permanentlyDenied, 'permanentlyDenied', isTrue),
      ],
    );
  });

  group('noise suppression', () {
    blocTest<TunerBloc, TunerState>(
      'stores the preference before listening',
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerNoiseSuppressionToggled(true)),
      expect: () => [
        isA<TunerState>()
            .having((state) => state.noiseSuppressionEnabled, 'noiseSuppressionEnabled', isTrue)
            .having((state) => state.status, 'status', TunerStatus.initial),
      ],
      verify: (_) {
        expect(audio.noiseSuppressionEnabled, isTrue);
        expect(audio.noiseSuppressionCalls, 1);
        expect(audio.startCalls, 0);
      },
    );

    blocTest<TunerBloc, TunerState>(
      'toggles while listening',
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) async {
        bloc.add(const TunerStarted());
        await pumpEventQueue();
        bloc.add(const TunerNoiseSuppressionToggled(true));
        await pumpEventQueue();
      },
      expect: () => [
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.starting,
        ),
        isA<TunerState>()
            .having((state) => state.status, 'status', TunerStatus.listening)
            .having((state) => state.noiseSuppressionEnabled, 'initial noiseSuppressionEnabled', isFalse),
        isA<TunerState>()
            .having((state) => state.status, 'status', TunerStatus.listening)
            .having((state) => state.noiseSuppressionEnabled, 'enabled noiseSuppressionEnabled', isTrue),
      ],
      verify: (_) {
        expect(audio.noiseSuppressionEnabled, isTrue);
        expect(audio.noiseSuppressionCalls, 1);
      },
    );

    blocTest<TunerBloc, TunerState>(
      'preserves the preference through preset changes',
      seed: () => TunerState(
        preset: kTuningPresets.first,
        noiseSuppressionEnabled: true,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerPresetSelected(.guitarStandard)),
      expect: () => [
        isA<TunerState>()
            .having((state) => state.noiseSuppressionEnabled, 'noiseSuppressionEnabled', isTrue)
            .having((state) => state.preset.id, 'preset', TuningId.guitarStandard),
      ],
    );
  });

  test('stops audio and disposes the analyzer when closed', () async {
    final bloc = TunerBloc(audio: audio, createAnalyzer: () => analyzer)..add(const TunerStarted());
    await pumpEventQueue();
    expect(audio.started, isTrue);
    expect(analyzer.started, isTrue);

    await bloc.close();

    expect(audio.stopCalls, 1);
    expect(audio.started, isFalse);
    expect(analyzer.started, isFalse);
  });

  group('preset and string selection', () {
    blocTest<TunerBloc, TunerState>(
      'selects a preset before listening',
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerPresetSelected(.guitarStandard)),
      expect: () => [
        isA<TunerState>().having((state) => state.preset.id, 'preset', TuningId.guitarStandard),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'keeps listening when the preset changes',
      seed: () => TunerState(
        preset: kTuningPresets.first,
        status: TunerStatus.listening,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerPresetSelected(.guitarStandard)),
      expect: () => [
        isA<TunerState>()
            .having((state) => state.preset.id, 'preset', TuningId.guitarStandard)
            .having((state) => state.status, 'status', TunerStatus.listening),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'selects a string manually',
      seed: () => TunerState(
        preset: _guitar,
        status: TunerStatus.listening,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerStringSelected(2)),
      expect: () => [
        isA<TunerState>()
            .having((state) => state.selectedStringIndex, 'selectedStringIndex', 2)
            .having((state) => state.status, 'status', TunerStatus.listening),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'returns to automatic matching',
      seed: () => TunerState(
        preset: _guitar,
        status: TunerStatus.listening,
        selectedStringIndex: 2,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerStringSelected(null)),
      expect: () => [
        isA<TunerState>().having(
          (state) => state.selectedStringIndex,
          'selectedStringIndex',
          isNull,
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'ignores an invalid string index',
      seed: () => TunerState(
        preset: _guitar,
        status: TunerStatus.listening,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(const TunerStringSelected(9)),
      expect: () => [],
    );
  });

  group('pitch updates', () {
    blocTest<TunerBloc, TunerState>(
      'matches the closest open string',
      seed: () => TunerState(
        preset: _guitar,
        status: TunerStatus.listening,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(TunerPitchUpdated(_reading(110))),
      expect: () => [
        isA<TunerState>()
            .having((state) => state.activeStringIndex, 'activeStringIndex', 1)
            .having((state) => state.activeStringLabel, 'label', 'A2'),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'smooths cents with an exponential moving average',
      seed: () => TunerState(
        preset: _guitar,
        status: TunerStatus.listening,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) {
        bloc
          ..add(TunerPitchUpdated(_reading(82.40689)))
          ..add(TunerPitchUpdated(_reading(_shifted(82.40689, 25))));
      },
      expect: () => [
        isA<TunerState>().having(
          (state) => state.smoothedCents,
          'first cents',
          closeTo(0, 0.1),
        ),
        isA<TunerState>().having(
          (state) => state.smoothedCents,
          'smoothed cents',
          closeTo(12.5, 0.1),
        ),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'measures against a manually selected string',
      seed: () => TunerState(
        preset: _guitar,
        status: TunerStatus.listening,
        selectedStringIndex: 0,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) => bloc.add(TunerPitchUpdated(_reading(110))),
      expect: () => [
        isA<TunerState>()
            .having((state) => state.activeStringIndex, 'activeStringIndex', 0)
            .having((state) => state.smoothedCents, 'cents', closeTo(500, 1)),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'clears the reading on silence',
      seed: () => TunerState(
        preset: _guitar,
        status: TunerStatus.listening,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) {
        bloc
          ..add(TunerPitchUpdated(_reading(110)))
          ..add(const TunerPitchUpdated(null))
          ..add(const TunerPitchUpdated(null));
      },
      expect: () => [
        isA<TunerState>().having(
          (state) => state.reading,
          'reading',
          isNotNull,
        ),
        isA<TunerState>()
            .having((state) => state.reading, 'reading', isNull)
            .having((state) => state.smoothedCents, 'cents', isNull)
            .having((state) => state.activeStringIndex, 'activeStringIndex', isNull),
      ],
    );

    blocTest<TunerBloc, TunerState>(
      'keeps the reading through a single dropout',
      seed: () => TunerState(
        preset: _guitar,
        status: TunerStatus.listening,
      ),
      build: () => TunerBloc(audio: audio, createAnalyzer: () => analyzer),
      act: (bloc) {
        bloc
          ..add(TunerPitchUpdated(_reading(110)))
          ..add(const TunerPitchUpdated(null));
      },
      expect: () => [
        isA<TunerState>().having(
          (state) => state.reading,
          'reading',
          isNotNull,
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.reading, isNotNull);
        expect(bloc.state.smoothedCents, isNotNull);
      },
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
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.starting,
        ),
        isA<TunerState>().having(
          (state) => state.status,
          'status',
          TunerStatus.listening,
        ),
        isA<TunerState>()
            .having((state) => state.status, 'status', TunerStatus.error)
            .having((state) => state.errorMessage, 'errorMessage', 'Ошибка аудиопотока'),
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
  int noiseSuppressionCalls = 0;
  @override
  bool noiseSuppressionEnabled = false;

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
  Future<void> setNoiseSuppression(bool enabled) async {
    if (noiseSuppressionEnabled == enabled) {
      return;
    }
    noiseSuppressionEnabled = enabled;
    noiseSuppressionCalls++;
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
