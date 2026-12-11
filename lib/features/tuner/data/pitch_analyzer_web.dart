import 'dart:async';

import '../../../core/dsp/pitch_detector.dart';
import '../../../core/music/note_mapper.dart';
import 'audio_types.dart';
import 'pitch_analyzer_base.dart';

PitchAnalyzer createPitchAnalyzer() => _InlinePitchAnalyzer();

final class _InlinePitchAnalyzer implements PitchAnalyzer {
  final _readings = StreamController<PitchReading?>.broadcast();
  PitchDetector? _detector;
  int? _sampleRate;

  @override
  Stream<PitchReading?> get readings => _readings.stream;

  @override
  Future<void> start() => Future<void>.value();

  @override
  void add(
    AudioFrame frame,
  ) {
    if (_readings.isClosed) {
      return;
    }
    if (_detector == null || _sampleRate != frame.sampleRate) {
      _sampleRate = frame.sampleRate;
      _detector = PitchDetector(sampleRate: frame.sampleRate.toDouble());
    }

    final detection = _detector!.detect(frame.samples);
    _readings.add(
      detection == null ? null : NoteMapper.fromFrequency(detection.frequency),
    );
  }

  @override
  Future<void> dispose() => _readings.close();
}
