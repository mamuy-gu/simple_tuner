import 'dart:async';
import 'dart:typed_data';

import 'frame_processor_base.dart';
import 'pcm16_frame_assembler.dart';

FrameProcessor createFrameProcessor({int frameSize = 4096}) => _InlineFrameProcessor(frameSize);

final class _InlineFrameProcessor implements FrameProcessor {
  new(int frameSize) : _assembler = Pcm16FrameAssembler(frameSize: frameSize);

  final Pcm16FrameAssembler _assembler;
  final StreamController<Float32List> _frames = StreamController<Float32List>();

  @override
  Stream<Float32List> get frames => _frames.stream;

  @override
  Future<void> start() => Future<void>.value();

  @override
  void add(Uint8List bytes) {
    if (_frames.isClosed) {
      return;
    }
    for (final frame in _assembler.add(bytes)) {
      _frames.add(frame);
    }
  }

  @override
  Future<void> dispose() => _frames.close();
}
