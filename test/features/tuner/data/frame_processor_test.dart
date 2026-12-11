import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/features/tuner/data/frame_processor.dart';

void main() {
  test('frame processor converts PCM16 in a worker isolate', () async {
    final processor = createFrameProcessor(frameSize: 4);
    await processor.start();

    final frameFuture = processor.frames.first.timeout(
      const Duration(seconds: 5),
    );
    processor.add(
      Uint8List.fromList(<int>[
        0x00, 0x40, // 0.5
        0x00, 0xC0, // -0.5
        0xFF, 0x7F, // 32767 -> ~1.0
        0x00, 0x80, // -1.0
      ]),
    );

    final frame = await frameFuture;
    expect(frame, <double>[0.5, -0.5, 32767 / 32768, -1.0]);

    await processor.dispose();
  });
}
