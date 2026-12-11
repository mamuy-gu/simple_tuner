import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/core/music/note_mapper.dart';
import 'package:simple_tuner/features/tuner/domain/tuning_preset.dart';

void main() {
  group('kTuningPresets', () {
    test('groups guitar tunings in picker order', () {
      final guitar = presetsFor(Instrument.guitar);

      expect(guitar.map((preset) => preset.title), <String>[
        'Стандартный',
        'Drop D',
        'Drop C',
      ]);
      expect(guitar.map((preset) => preset.id), <TuningId>[
        TuningId.guitarStandard,
        TuningId.guitarDropD,
        TuningId.guitarDropC,
      ]);
    });

    test('exposes the single bass and ukulele tunings', () {
      expect(presetsFor(Instrument.bass), hasLength(1));
      expect(presetsFor(Instrument.ukulele), hasLength(1));
      expect(presetsFor(Instrument.chromatic), hasLength(1));
    });

    test('marks chromatic as the only preset without strings', () {
      final chromatic = presetsFor(Instrument.chromatic).single;

      expect(chromatic.isChromatic, isTrue);
      expect(chromatic.stringLabels, isEmpty);

      for (final preset in kTuningPresets.where((p) => !p.isChromatic)) {
        expect(preset.isChromatic, isFalse);
        expect(preset.stringLabels, isNotEmpty);
      }
    });
  });

  group('open strings', () {
    test('lists standard guitar strings from lowest to highest', () {
      final preset = presetsFor(Instrument.guitar).first;

      expect(preset.stringLabels, <String>[
        'E2',
        'A2',
        'D3',
        'G3',
        'B3',
        'E4',
      ]);
    });

    test('lists Drop D and Drop C strings', () {
      final dropD = presetsFor(Instrument.guitar)[1];
      final dropC = presetsFor(Instrument.guitar)[2];

      expect(dropD.stringLabels, <String>[
        'D2',
        'A2',
        'D3',
        'G3',
        'B3',
        'E4',
      ]);
      expect(dropC.stringLabels, <String>[
        'C2',
        'G2',
        'C3',
        'F3',
        'A3',
        'D4',
      ]);
    });

    test('lists standard bass strings E1 A1 D2 G2', () {
      final bass = presetsFor(Instrument.bass).single;

      expect(bass.stringLabels, <String>['E1', 'A1', 'D2', 'G2']);
      expect(bass.stringFrequencies, <Matcher>[
        closeTo(41.20344, 0.001),
        closeTo(55.0, 0.001),
        closeTo(73.41619, 0.001),
        closeTo(97.99886, 0.001),
      ]);
    });

    test('lists reentrant ukulele strings G4 C4 E4 A4', () {
      final ukulele = presetsFor(Instrument.ukulele).single;

      expect(ukulele.stringLabels, <String>['G4', 'C4', 'E4', 'A4']);
    });

    test('tunes every open string to itself at zero cents', () {
      for (final preset in kTuningPresets) {
        for (final midiNote in preset.openStrings) {
          final reading = NoteMapper.fromFrequency(
            NoteMapper.targetHz(midiNote),
          )!;

          expect(reading.midiNote, midiNote);
          expect(reading.cents, 0);
          expect(reading.isInTune, isTrue);
        }
      }
    });
  });
}
