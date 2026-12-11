import 'frame_processor_base.dart';
import 'frame_processor_web.dart' if (dart.library.io) 'frame_processor_io.dart' as impl;

/// Creates a frame processor for the current platform.
///
/// Native platforms use a dedicated isolate; web runs inline because
/// `dart:isolate` is not available in the browser.
FrameProcessor createFrameProcessor({int frameSize = 4096}) => impl.createFrameProcessor(frameSize: frameSize);
