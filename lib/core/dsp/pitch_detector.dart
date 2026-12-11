import 'dart:math' as math;
import 'dart:typed_data';

/// Detected pitch and the confidence of the YIN estimate.
typedef PitchDetection = ({double frequency, double confidence});

/// Monophonic pitch detector based on the YIN algorithm.
///
/// Feed it normalized samples in `-1.0..1.0`. The detector removes the DC
/// offset, applies an RMS gate and returns `null` for silence, noise and
/// buffers shorter than [minimumSamples].
final class PitchDetector {
  const new({
    this.sampleRate = 44100,
    this.minFrequency = 32.7032,
    this.maxFrequency = 4186.009,
    this.rmsThreshold = 0.01,
    this.yinThreshold = 0.15,
  });

  /// Sample rate of the input passed to [detect], in Hz.
  final double sampleRate;

  /// Lowest detectable frequency in Hz, C1.
  final double minFrequency;

  /// Highest detectable frequency in Hz, C8.
  final double maxFrequency;

  /// RMS below this value is treated as silence.
  final double rmsThreshold;

  /// YIN absolute threshold for the first cumulative mean dip.
  final double yinThreshold;

  /// Boundary notes are kept within this many cents of the nominal range, so
  /// one-lag quantization does not drop C1 or C8.
  static const _rangeToleranceCents = 2.0;

  /// Minimum number of samples needed to observe two periods at [minFrequency].
  int get minimumSamples => (sampleRate / minFrequency * 2).ceil();

  /// Detects the fundamental frequency of [samples].
  ///
  /// Returns `null` when the buffer is too short, too quiet or has no period
  /// that passes [yinThreshold].
  PitchDetection? detect(
    Float32List samples,
  ) {
    if (samples.length < minimumSamples) {
      return null;
    }

    final centered = _removeDc(samples);
    if (_rms(centered) < rmsThreshold) {
      return null;
    }

    final tauMin = math.max(2, (sampleRate / maxFrequency).floor());
    final tauMax = math.min(
      (sampleRate / minFrequency).ceil(),
      samples.length ~/ 2,
    );
    if (tauMax <= tauMin) {
      return null;
    }

    final window = samples.length - tauMax;
    final difference = Float64List(tauMax + 1);
    for (var tau = 1; tau <= tauMax; tau++) {
      var sum = 0.0;
      for (var i = 0; i < window; i++) {
        final delta = centered[i] - centered[i + tau];
        sum += delta * delta;
      }
      difference[tau] = sum;
    }

    final cmnd = Float64List(tauMax + 1);
    var runningSum = 0.0;
    for (var tau = 1; tau <= tauMax; tau++) {
      runningSum += difference[tau];
      cmnd[tau] = runningSum == 0 ? 1.0 : difference[tau] * tau / runningSum;
    }

    final tau = _firstDip(cmnd, tauMin, tauMax);
    if (tau == null) {
      return null;
    }

    final refinedTau = _refine(difference, tau, tauMin, tauMax);
    final frequency = sampleRate / refinedTau;
    final minAllowed = minFrequency * math.pow(2, -_rangeToleranceCents / 1200).toDouble();
    final maxAllowed = maxFrequency * math.pow(2, _rangeToleranceCents / 1200).toDouble();
    if (frequency < minAllowed || frequency > maxAllowed) {
      return null;
    }

    return (
      frequency: frequency,
      confidence: (1.0 - cmnd[tau]).clamp(0.0, 1.0).toDouble(),
    );
  }

  int? _firstDip(
    Float64List cmnd,
    int tauMin,
    int tauMax,
  ) {
    for (var tau = tauMin; tau <= tauMax; tau++) {
      if (cmnd[tau] >= yinThreshold) {
        continue;
      }
      while (tau + 1 <= tauMax && cmnd[tau + 1] < cmnd[tau]) {
        tau++;
      }
      return tau;
    }
    return null;
  }

  double _refine(
    Float64List difference,
    int tau,
    int tauMin,
    int tauMax,
  ) {
    if (tau <= tauMin || tau >= tauMax) {
      return tau.toDouble();
    }

    final before = difference[tau - 1];
    final at = difference[tau];
    final after = difference[tau + 1];
    final denominator = 2 * (2 * at - after - before);
    if (denominator == 0) {
      return tau.toDouble();
    }
    return tau + (after - before) / denominator;
  }

  static Float64List _removeDc(
    Float32List samples,
  ) {
    var sum = 0.0;
    for (final sample in samples) {
      sum += sample;
    }

    final mean = sum / samples.length;
    final centered = Float64List(samples.length);
    for (var i = 0; i < samples.length; i++) {
      centered[i] = samples[i] - mean;
    }
    return centered;
  }

  static double _rms(
    Float64List samples,
  ) {
    var sum = 0.0;
    for (final sample in samples) {
      sum += sample * sample;
    }
    return math.sqrt(sum / samples.length);
  }
}
