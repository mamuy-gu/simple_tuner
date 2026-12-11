import 'dart:async';
import 'dart:isolate';

import '../../../core/dsp/pitch_detector.dart';
import '../../../core/music/note_mapper.dart';
import 'audio_types.dart';
import 'pitch_analyzer_base.dart';

PitchAnalyzer createPitchAnalyzer() => _IsolatePitchAnalyzer();

final class _IsolatePitchAnalyzer implements PitchAnalyzer {
  final _readings = StreamController<PitchReading?>.broadcast();
  final _responses = ReceivePort();
  final _ready = Completer<SendPort>();
  Isolate? _isolate;
  SendPort? _sendPort;

  @override
  Stream<PitchReading?> get readings => _readings.stream;

  @override
  Future<void> start() async {
    _isolate = await Isolate.spawn(
      _analyze,
      _responses.sendPort,
      onError: _responses.sendPort,
    );
    _responses.listen(_onMessage);

    _sendPort = await _ready.future;
  }

  @override
  void add(
    AudioFrame frame,
  ) {
    _sendPort?.send(frame);
  }

  @override
  Future<void> dispose() async {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _sendPort = null;
    _responses.close();
    await _readings.close();
  }

  void _onMessage(
    Object? message,
  ) {
    if (message is SendPort) {
      _ready.complete(message);
    } else if (message == null) {
      _readings.add(null);
    } else if (message is PitchReading) {
      _readings.add(message);
    } else if (message is List) {
      _readings.addError(StateError('Pitch analyzer failed: ${message[1]}'));
    }
  }
}

void _analyze(
  SendPort output,
) {
  final input = ReceivePort();
  output.send(input.sendPort);

  PitchDetector? detector;
  var sampleRate = 0;
  input.listen((message) {
    if (message is AudioFrame) {
      if (detector == null || sampleRate != message.sampleRate) {
        sampleRate = message.sampleRate;
        detector = PitchDetector(sampleRate: sampleRate.toDouble());
      }

      final detection = detector!.detect(message.samples);
      output.send(
        detection == null ? null : NoteMapper.fromFrequency(detection.frequency),
      );
    }
  });
}
