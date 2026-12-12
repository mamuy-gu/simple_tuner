import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/core/dsp/pitch_detector.dart';
import 'package:simple_tuner/core/music/note_mapper.dart';

const _sampleRate = 44100.0;
const _bufferSize = 4096;
const _detector = PitchDetector();

Float32List _sine(
  double hz, {
  double amplitude = 0.8,
  double dcOffset = 0.0,
  int length = _bufferSize,
  double sampleRate = _sampleRate,
}) {
  final samples = Float32List(length);
  for (var i = 0; i < length; i++) {
    samples[i] = amplitude * math.sin(2 * math.pi * hz * i / sampleRate) + dcOffset;
  }
  return samples;
}

double _cents(
  double detected,
  double expected,
) => 1200 * math.log(detected / expected) / math.ln2;

void _expectFrequency(
  PitchDetection? detection,
  double expected,
) {
  expect(detection, isNotNull, reason: 'no pitch for $expected Hz');
  final (:frequency, :confidence) = detection!;

  expect(
    _cents(frequency, expected).abs(),
    lessThanOrEqualTo(1.0),
    reason: 'expected $expected Hz, got $frequency Hz',
  );
  expect(confidence, inInclusiveRange(0.0, 1.0));
}

void main() {
  group('PitchDetector', () {
    test('detects standard guitar open strings', () {
      const strings = [
        82.40689,
        110.0,
        146.83238,
        195.99772,
        246.94165,
        329.62756,
      ];

      for (final hz in strings) {
        _expectFrequency(_detector.detect(_sine(hz)), hz);
      }
    });

    test('detects bass E1 and the C1..C8 edges', () {
      const frequencies = [41.20344, 32.7032, 4186.009];

      for (final hz in frequencies) {
        _expectFrequency(_detector.detect(_sine(hz)), hz);
      }
    });

    test('keeps detuned strings within one cent', () {
      for (final offset in [-25, 25]) {
        final hz = 440 * math.pow(2, offset / 1200).toDouble();

        _expectFrequency(_detector.detect(_sine(hz)), hz);
      }
    });

    test('removes a DC offset', () {
      _expectFrequency(_detector.detect(_sine(110, dcOffset: 0.3)), 110);
    });

    test('respects the RMS gate', () {
      expect(_detector.detect(_sine(110, amplitude: 0.001)), isNull);
      _expectFrequency(_detector.detect(_sine(110, amplitude: 0.02)), 110);
    });

    test('accepts quiet notes just above the RMS gate', () {
      // RMS is amplitude / sqrt(2): 0.0015 -> ~0.0011 (below 0.0015),
      // 0.004 -> ~0.0028 (above).
      expect(_detector.detect(_sine(110, amplitude: 0.0015)), isNull);
      _expectFrequency(_detector.detect(_sine(110, amplitude: 0.004)), 110);
    });

    test('returns null for silence and short buffers', () {
      expect(_detector.detect(Float32List(_bufferSize)), isNull);
      expect(
        _detector.detect(Float32List(_detector.minimumSamples - 1)),
        isNull,
      );
      expect(_detector.detect(Float32List(0)), isNull);
    });

    test('rejects white noise', () {
      final random = math.Random(42);
      final noise = Float32List(_bufferSize);
      for (var i = 0; i < noise.length; i++) {
        noise[i] = (random.nextDouble() * 2 - 1) * 0.2;
      }

      expect(_detector.detect(noise), isNull);
    });

    test('stays within one cent across the range', () {
      for (var hz = 40.0; hz <= 1000; hz += 60) {
        _expectFrequency(_detector.detect(_sine(hz)), hz);
      }
    });

    test('derives the minimum buffer from C1', () {
      expect(_detector.minimumSamples, (_sampleRate / 32.7032 * 2).ceil());
      expect(
        _detector.minFrequency,
        closeTo(NoteMapper.targetHz(kMinMidiNote), 0.001),
      );
      expect(
        _detector.maxFrequency,
        closeTo(NoteMapper.targetHz(kMaxMidiNote), 0.001),
      );
    });
  });
}
