import 'pitch_analyzer_base.dart';
import 'pitch_analyzer_web.dart' if (dart.library.io) 'pitch_analyzer_io.dart' as impl;

/// Creates a pitch analyzer for the current platform.
PitchAnalyzer createPitchAnalyzer() => impl.createPitchAnalyzer();
