import 'dart:typed_data';

/// Converts little-endian PCM16 chunks into normalized float frames.
///
/// Chunks may split a sample across their boundary; the assembler keeps the
/// pending byte until the next chunk arrives.
final class Pcm16FrameAssembler {
  new({
    this.frameSize = 4096,
  }) : assert(frameSize > 0, 'frameSize must be positive') {
    _frame = Float32List(frameSize);
  }

  /// Number of samples in each emitted frame.
  final int frameSize;

  var _frame = Float32List(0);
  var _offset = 0;
  int? _pendingLowByte;

  /// Adds [bytes] and returns every frame completed by this chunk.
  List<Float32List> add(
    Uint8List bytes,
  ) {
    final frames = <Float32List>[];
    var index = 0;

    final pending = _pendingLowByte;
    if (pending != null && bytes.isNotEmpty) {
      _append(_decode(pending, bytes[0]), frames);
      _pendingLowByte = null;
      index = 1;
    }

    for (; index + 1 < bytes.length; index += 2) {
      _append(_decode(bytes[index], bytes[index + 1]), frames);
    }

    if (index < bytes.length) {
      _pendingLowByte = bytes[index];
    }
    return frames;
  }

  /// Drops partial state before a new recording session.
  void reset() {
    _frame = Float32List(frameSize);
    _offset = 0;
    _pendingLowByte = null;
  }

  void _append(
    double sample,
    List<Float32List> frames,
  ) {
    _frame[_offset++] = sample;
    if (_offset == frameSize) {
      frames.add(_frame);
      _frame = Float32List(frameSize);
      _offset = 0;
    }
  }

  static double _decode(
    int low,
    int high,
  ) {
    final value = high << 8 | low;
    final signed = value >= 0x8000 ? value - 0x10000 : value;
    return signed / 32768.0;
  }
}
