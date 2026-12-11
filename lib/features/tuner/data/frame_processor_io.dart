import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'frame_processor_base.dart';
import 'pcm16_frame_assembler.dart';

FrameProcessor createFrameProcessor({int frameSize = 4096}) => _IsolateFrameProcessor(frameSize);

final class _IsolateFrameProcessor implements FrameProcessor {
  new(this._frameSize);

  final int _frameSize;
  final StreamController<Float32List> _frames = StreamController<Float32List>();
  final ReceivePort _responses = ReceivePort();
  final Completer<SendPort> _ready = Completer<SendPort>();
  Isolate? _isolate;
  SendPort? _sendPort;

  @override
  Stream<Float32List> get frames => _frames.stream;

  @override
  Future<void> start() async {
    _isolate = await Isolate.spawn(
      _processFrames,
      _responses.sendPort,
      onError: _responses.sendPort,
    );
    _responses.listen(_onMessage);

    _sendPort = await _ready.future;
    _sendPort!.send(_frameSize);
  }

  @override
  void add(Uint8List bytes) {
    _sendPort?.send(bytes);
  }

  @override
  Future<void> dispose() async {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _sendPort = null;
    _responses.close();
    await _frames.close();
  }

  void _onMessage(Object? message) {
    if (message is SendPort) {
      _ready.complete(message);
    } else if (message is Float32List) {
      _frames.add(message);
    } else if (message is List) {
      _frames.addError(StateError('Frame processor failed: ${message[1]}'));
    }
  }
}

void _processFrames(SendPort output) {
  final input = ReceivePort();
  output.send(input.sendPort);

  var assembler = Pcm16FrameAssembler();
  input.listen((message) {
    if (message is int) {
      assembler = Pcm16FrameAssembler(frameSize: message);
    } else if (message is Uint8List) {
      for (final frame in assembler.add(message)) {
        output.send(frame);
      }
    }
  });
}
