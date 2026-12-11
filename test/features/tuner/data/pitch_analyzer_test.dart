import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/features/tuner/data/pitch_analyzer.dart';

Float32List _sine(
  double hz,
) {
  const sampleRate = 44100;
  const length = 4096;
  final samples = Float32List(length);
  for (var i = 0; i < length; i++) {
    samples[i] = 0.8 * math.sin(2 * math.pi * hz * i / sampleRate);
  }
  return samples;
}

void main() {
  test('analyzer detects a sine wave in a worker isolate', () async {
    final analyzer = createPitchAnalyzer();
    await analyzer.start();

    final readingFuture = analyzer.readings.first.timeout(
      const Duration(seconds: 5),
    );
    analyzer.add((samples: _sine(110), sampleRate: 44100));

    final reading = await readingFuture;
    expect(reading, isNotNull);
    expect(reading!.spn, 'A2');
    expect(reading.cents.abs(), lessThan(1));

    await analyzer.dispose();
  });
}
