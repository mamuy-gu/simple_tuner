import '../../../core/music/note_mapper.dart';

/// Instrument family shown as the top level of the preset picker.
enum Instrument {
  chromatic('Хроматический'),
  guitar('Гитара'),
  bass('Бас-гитара'),
  ukulele('Укулеле');

  const Instrument(this.label);

  /// Russian label for the UI.
  final String label;
}

/// Identifier of a built-in tuning.
enum TuningId {
  chromatic,
  guitarStandard,
  guitarDropD,
  guitarDropC,
  bassStandard,
  ukuleleStandard,
}

/// Built-in tuning: a name plus the open strings it contains.
final class TuningPreset {
  const TuningPreset({
    required this.id,
    required this.title,
    required this.instrument,
    required this.openStrings,
  });

  final TuningId id;

  /// Russian name shown inside an instrument group.
  final String title;

  final Instrument instrument;

  /// Open strings as MIDI notes, lowest string first.
  final List<int> openStrings;

  /// Chromatic mode listens to every note instead of a fixed string set.
  bool get isChromatic => openStrings.isEmpty;

  /// Open strings in international notation: `['E2', 'A2', ...]`.
  List<String> get stringLabels => <String>[
    for (final midiNote in openStrings) NoteMapper.spn(midiNote),
  ];

  /// Frequencies of the open strings in Hz.
  List<double> get stringFrequencies => <double>[
    for (final midiNote in openStrings) NoteMapper.targetHz(midiNote),
  ];
}

/// Built-in presets in picker order.
const List<TuningPreset> kTuningPresets = <TuningPreset>[
  TuningPreset(
    id: TuningId.chromatic,
    title: 'Хроматический',
    instrument: Instrument.chromatic,
    openStrings: <int>[],
  ),
  TuningPreset(
    id: TuningId.guitarStandard,
    title: 'Стандартный',
    instrument: Instrument.guitar,
    openStrings: <int>[40, 45, 50, 55, 59, 64], // E2 A2 D3 G3 B3 E4
  ),
  TuningPreset(
    id: TuningId.guitarDropD,
    title: 'Drop D',
    instrument: Instrument.guitar,
    openStrings: <int>[38, 45, 50, 55, 59, 64], // D2 A2 D3 G3 B3 E4
  ),
  TuningPreset(
    id: TuningId.guitarDropC,
    title: 'Drop C',
    instrument: Instrument.guitar,
    openStrings: <int>[36, 43, 48, 53, 57, 62], // C2 G2 C3 F3 A3 D4
  ),
  TuningPreset(
    id: TuningId.bassStandard,
    title: 'Стандартный',
    instrument: Instrument.bass,
    openStrings: <int>[28, 33, 38, 43], // E1 A1 D2 G2
  ),
  TuningPreset(
    id: TuningId.ukuleleStandard,
    title: 'Стандартный GCEA',
    instrument: Instrument.ukulele,
    openStrings: <int>[67, 60, 64, 69], // G4 C4 E4 A4
  ),
];

/// Presets of [instrument] in picker order.
List<TuningPreset> presetsFor(Instrument instrument) => <TuningPreset>[
  for (final preset in kTuningPresets)
    if (preset.instrument == instrument) preset,
];
