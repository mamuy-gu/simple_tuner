import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/core/music/note_mapper.dart';

void main() {
  group('russianOctaveName', () {
    test('names every octave from C0 to C8', () {
      const expected = <int, String>{
        0: 'Субконтроктава',
        1: 'Контроктава',
        2: 'Большая октава',
        3: 'Малая октава',
        4: 'Первая октава',
        5: 'Вторая октава',
        6: 'Третья октава',
        7: 'Четвертая октава',
        8: 'Пятая октава',
      };

      expected.forEach(
        (octave, name) => expect(russianOctaveName(octave), name),
      );
    });

    test('rejects octaves outside C0..C8', () {
      expect(() => russianOctaveName(9), throwsArgumentError);
      expect(() => russianOctaveName(-1), throwsArgumentError);
    });
  });

  group('NoteMapper.fromFrequency', () {
    test('A4 is exact at 440 Hz', () {
      final reading = NoteMapper.fromFrequency(440)!;

      expect(reading.midiNote, 69);
      expect(reading.spn, 'A4');
      expect(reading.russianOctave, 'Первая октава');
      expect(reading.cents, 0);
      expect(reading.targetFrequency, closeTo(440, 0.001));
    });

    test('maps the C1 and C8 boundaries', () {
      final low = NoteMapper.fromFrequency(NoteMapper.targetHz(24))!;
      expect(low.midiNote, 24);
      expect(low.spn, 'C1');
      expect(low.russianOctave, 'Контроктава');
      expect(low.cents, 0);

      final high = NoteMapper.fromFrequency(NoteMapper.targetHz(108))!;
      expect(high.midiNote, 108);
      expect(high.spn, 'C8');
      expect(high.russianOctave, 'Пятая октава');
      expect(high.cents, 0);
    });

    test('returns null more than 50 cents outside C1..C8', () {
      final belowC1 = NoteMapper.targetHz(24) * math.pow(2, -60 / 1200);
      final aboveC8 = NoteMapper.targetHz(108) * math.pow(2, 60 / 1200);

      expect(NoteMapper.fromFrequency(belowC1), isNull);
      expect(NoteMapper.fromFrequency(aboveC8), isNull);
    });

    test('keeps the nearest note just outside the range', () {
      final belowC1 = NoteMapper.targetHz(24) * math.pow(2, -40 / 1200);
      final reading = NoteMapper.fromFrequency(belowC1)!;

      expect(reading.spn, 'C1');
      expect(reading.cents, closeTo(-40, 0.05));
    });

    test('rejects zero, negative and non finite input', () {
      expect(NoteMapper.fromFrequency(0), isNull);
      expect(NoteMapper.fromFrequency(-110), isNull);
      expect(NoteMapper.fromFrequency(double.nan), isNull);
      expect(NoteMapper.fromFrequency(double.infinity), isNull);
    });

    test('maps standard guitar open strings', () {
      const guitar = <String, double>{
        'E2': 82.40689,
        'A2': 110.0,
        'D3': 146.83238,
        'G3': 195.99772,
        'B3': 246.94165,
        'E4': 329.62756,
      };

      guitar.forEach((spn, hz) {
        final reading = NoteMapper.fromFrequency(hz)!;
        expect(reading.spn, spn);
        expect(reading.cents.abs(), lessThan(0.1));
        expect(reading.frequency, hz);
      });
    });

    test('reports sharp and flat cents symmetrically', () {
      final sharp = NoteMapper.fromFrequency(440.0 * math.pow(2, 25 / 1200))!;
      final flat = NoteMapper.fromFrequency(440.0 * math.pow(2, -25 / 1200))!;

      expect(sharp.cents, closeTo(25, 0.05));
      expect(flat.cents, closeTo(-25, 0.05));
      expect(sharp.spn, 'A4');
      expect(flat.spn, 'A4');
    });

    test('names sharps with a hash', () {
      final reading = NoteMapper.fromFrequency(NoteMapper.targetHz(54))!;

      expect(reading.noteName, 'F#');
      expect(reading.spn, 'F#3');
      expect(reading.octave, 3);
      expect(reading.russianOctave, 'Малая октава');
    });

    test('keeps every reading inside -50..50 cents', () {
      for (var hz = 20.0; hz < 5000; hz += 7.3) {
        final reading = NoteMapper.fromFrequency(hz);
        if (reading == null) continue;

        expect(reading.cents.abs(), lessThanOrEqualTo(50));
        expect(reading.midiNote, inInclusiveRange(24, 108));
      }
    });
  });

  group('PitchReading', () {
    test('exposes both octave notations', () {
      final reading = NoteMapper.fromFrequency(NoteMapper.targetHz(40))!;

      expect(reading.spn, 'E2');
      expect(reading.russianOctave, 'Большая октава');
    });

    test('flags readings within 3 cents as in tune', () {
      final inTune = NoteMapper.fromFrequency(440.0 * math.pow(2, 2.9 / 1200))!;
      final outOfTune = NoteMapper.fromFrequency(
        440.0 * math.pow(2, 3.5 / 1200),
      )!;

      expect(inTune.isInTune, isTrue);
      expect(outOfTune.isInTune, isFalse);
    });

    test('has value equality', () {
      final first = NoteMapper.fromFrequency(440)!;
      final second = NoteMapper.fromFrequency(440)!;

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });
  });
}
