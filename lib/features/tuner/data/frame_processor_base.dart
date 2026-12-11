import 'dart:typed_data';

/// Turns raw PCM16 chunks into normalized float frames.
abstract interface class FrameProcessor {
  /// Normalized samples in `-1.0..1.0`.
  Stream<Float32List> get frames;

  /// Starts the worker and makes [add] safe to call.
  Future<void> start();

  /// Feeds little-endian PCM16 bytes.
  void add(
    Uint8List bytes,
  );

  /// Stops the worker and closes [frames].
  Future<void> dispose();
}
