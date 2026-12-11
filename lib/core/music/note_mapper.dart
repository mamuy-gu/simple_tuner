import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// Reference pitch of A4 fixed by the MVP spec.
const double kA4Hz = 440.0;

/// Lowest supported note: C1 (MIDI 24).
const int kMinMidiNote = 24;

/// Highest supported note: C8 (MIDI 108).
const int kMaxMidiNote = 108;

/// Deviation in cents still treated as in tune by the gauge.
const double kInTuneCents = 3.0;

const _noteNames = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
];

/// Russian octave name for an octave in scientific pitch notation.
///
/// Throws [ArgumentError] outside the C0..C8 range of the table.
String russianOctaveName(
  int octave,
) => switch (octave) {
  0 => 'Субконтроктава',
  1 => 'Контроктава',
  2 => 'Большая октава',
  3 => 'Малая октава',
  4 => 'Первая октава',
  5 => 'Вторая октава',
  6 => 'Третья октава',
  7 => 'Четвертая октава',
  8 => 'Пятая октава',
  _ => throw ArgumentError.value(octave, 'octave', 'Outside C0..C8'),
};

/// Snapshot of a measured frequency rounded to the nearest note.
final class PitchReading extends Equatable {
  const new({
    required this.frequency,
    required this.midiNote,
    required this.cents,
    required this.targetFrequency,
  });

  /// Measured frequency in Hz.
  final double frequency;

  /// Nearest MIDI note, always inside `kMinMidiNote..kMaxMidiNote`.
  final int midiNote;

  /// Deviation from [midiNote] in cents, `-50.0..50.0`, one decimal.
  final double cents;

  /// Frequency of [midiNote] in Hz.
  final double targetFrequency;

  /// Pitch class in scientific pitch notation: `C`, `F#`, `A`.
  String get noteName => _noteNames[midiNote % 12];

  /// Octave in scientific pitch notation: 1 for `C1`, 4 for `A4`.
  int get octave => midiNote ~/ 12 - 1;

  /// International notation: `E2`, `F#3`, `A4`.
  String get spn => '$noteName$octave';

  /// Russian octave name: `Большая октава`.
  String get russianOctave => russianOctaveName(octave);

  /// Whether [cents] is inside [kInTuneCents].
  bool get isInTune => cents.abs() <= kInTuneCents;

  @override
  List<Object?> get props => [frequency, midiNote, cents, targetFrequency];
}

/// Converts frequencies to notes using a fixed A4 reference.
///
/// This is a namespace of pure functions and intentionally has no instance
/// members.
// ignore: avoid_classes_with_only_static_members
abstract final class NoteMapper {
  /// Maps [hz] to the nearest note.
  ///
  /// Returns `null` when the frequency sits more than 50 cents outside
  /// C1..C8, so silence, noise and clipping never produce a note.
  static PitchReading? fromFrequency(
    double hz,
  ) {
    if (!hz.isFinite || hz <= 0) {
      return null;
    }

    final midiNote = (69 + 12 * _log2(hz / kA4Hz)).round();
    if (midiNote < kMinMidiNote || midiNote > kMaxMidiNote) {
      return null;
    }

    final target = targetHz(midiNote);
    return PitchReading(
      frequency: hz,
      midiNote: midiNote,
      cents: _roundCents(centsOffset(hz, midiNote)),
      targetFrequency: target,
    );
  }

  /// Frequency of [midiNote] in Hz.
  static double targetHz(
    int midiNote,
  ) => kA4Hz * math.pow(2, (midiNote - 69) / 12).toDouble();

  /// Deviation of [hz] from [midiNote] in cents, `-50.0..50.0`.
  static double centsOffset(
    double hz,
    int midiNote,
  ) => 1200 * _log2(hz / targetHz(midiNote));

  /// International notation of [midiNote]: `E2`, `F#3`, `A4`.
  static String spn(
    int midiNote,
  ) => '${_noteNames[midiNote % 12]}${midiNote ~/ 12 - 1}';

  static double _log2(
    double value,
  ) => math.log(value) / math.ln2;

  static double _roundCents(
    double cents,
  ) => (cents * 10).roundToDouble() / 10;
}
