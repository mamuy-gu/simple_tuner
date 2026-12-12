import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_tuner/core/music/note_mapper.dart';
import 'package:simple_tuner/core/theme/app_theme.dart';
import 'package:simple_tuner/features/tuner/data/audio_input_service.dart';
import 'package:simple_tuner/features/tuner/data/pitch_analyzer_base.dart';
import 'package:simple_tuner/features/tuner/domain/tuning_preset.dart';
import 'package:simple_tuner/features/tuner/presentation/tuner_bloc/tuner_bloc.dart';
import 'package:simple_tuner/features/tuner/presentation/tuner_bloc/tuner_state.dart';
import 'package:simple_tuner/features/tuner/presentation/tuner_screen.dart';

void main() {
  testWidgets('renders the initial tuner screen', (tester) async {
    final audio = _FakeAudioSource();
    final analyzer = _FakePitchAnalyzer();
    final bloc = TunerBloc(audio: audio, createAnalyzer: () => analyzer);
    addTearDown(() async {
      await bloc.close();
      await audio.dispose();
    });

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          theme: buildTunerTheme(),
          home: const TunerScreen(),
        ),
      ),
    );

    expect(find.byType(TunerScreen), findsOneWidget);
    expect(find.text('Микрофон включается...'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('retries the microphone after a permission denial', (tester) async {
    final audio = _FakeAudioSource();
    final analyzer = _FakePitchAnalyzer();
    final bloc = TunerBloc(audio: audio, createAnalyzer: () => analyzer);
    addTearDown(() async {
      await bloc.close();
      await audio.dispose();
    });

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          theme: buildTunerTheme(),
          home: const TunerScreen(),
        ),
      ),
    );

    bloc.emit(TunerState(preset: kTuningPresets.first, status: TunerStatus.permissionDenied));
    await tester.pump();
    expect(find.text('Нет доступа к микрофону'), findsOneWidget);

    await tester.tap(find.byType(TunerScreen));
    await tester.pumpAndSettle();

    expect(audio.startCalls, 1);
    expect(bloc.state.status, TunerStatus.listening);
  });

  testWidgets('toggles noise suppression', (tester) async {
    final audio = _FakeAudioSource();
    final analyzer = _FakePitchAnalyzer();
    final bloc = TunerBloc(audio: audio, createAnalyzer: () => analyzer);
    addTearDown(() async {
      await bloc.close();
      await audio.dispose();
    });

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          theme: buildTunerTheme(),
          home: const TunerScreen(),
        ),
      ),
    );

    expect(find.text('Шумоподавление'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(bloc.state.noiseSuppressionEnabled, isTrue);
    expect(audio.noiseSuppressionEnabled, isTrue);
    expect(audio.noiseSuppressionCalls, 1);
  });

  testWidgets('shows the note readout', (tester) async {
    final audio = _FakeAudioSource();
    final analyzer = _FakePitchAnalyzer();
    final bloc = TunerBloc(audio: audio, createAnalyzer: () => analyzer);
    addTearDown(() async {
      await bloc.close();
      await audio.dispose();
    });

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          theme: buildTunerTheme(),
          home: const TunerScreen(),
        ),
      ),
    );

    final guitar = kTuningPresets.firstWhere(
      (preset) => preset.id == .guitarStandard,
    );
    final reading = NoteMapper.fromFrequency(82.40689)!;
    bloc.emit(
      TunerState(
        preset: guitar,
        status: TunerStatus.listening,
        reading: reading,
        smoothedCents: 10,
        activeStringIndex: 0,
      ),
    );
    await tester.pump();

    expect(
      find.descendant(of: find.byType(Card), matching: find.text('E2')),
      findsOneWidget,
    );
    expect(find.text('Большая октава'), findsOneWidget);
    expect(find.text('82.4 Гц'), findsOneWidget);
    expect(find.text('+10.0 ¢'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
}

final class _FakeAudioSource implements TunerAudioSource {
  final _frames = StreamController<AudioFrame>.broadcast();
  int startCalls = 0;
  int noiseSuppressionCalls = 0;
  @override
  bool noiseSuppressionEnabled = false;

  @override
  Stream<AudioFrame> get frames => _frames.stream;

  @override
  Future<MicrophonePermission> requestPermission() async => .granted;

  @override
  Future<void> start() async {
    startCalls++;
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
  Future<void> stop() async {}

  Future<void> dispose() async {
    await _frames.close();
  }
}

final class _FakePitchAnalyzer implements PitchAnalyzer {
  final _readings = StreamController<PitchReading?>.broadcast();

  @override
  Stream<PitchReading?> get readings => _readings.stream;

  @override
  Future<void> start() async {}

  @override
  void add(AudioFrame frame) {}

  @override
  Future<void> dispose() async {
    await _readings.close();
  }
}
