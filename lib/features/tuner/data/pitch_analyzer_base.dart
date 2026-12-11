import '../../../core/music/note_mapper.dart';
import 'audio_types.dart';

/// Turns captured frames into note readings off the UI thread where possible.
abstract interface class PitchAnalyzer {
  /// Raw readings; `null` means the frame has no stable pitch.
  Stream<PitchReading?> get readings;

  /// Starts the worker.
  Future<void> start();

  /// Queues a frame for analysis.
  void add(
    AudioFrame frame,
  );

  /// Stops the worker and closes [readings].
  Future<void> dispose();
}
