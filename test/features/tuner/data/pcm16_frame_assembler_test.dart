import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_tuner/features/tuner/data/pcm16_frame_assembler.dart';

void main() {
  group('Pcm16FrameAssembler', () {
    test('normalizes signed 16-bit samples', () {
      final assembler = Pcm16FrameAssembler(frameSize: 4);
      final frames = assembler.add(
        Uint8List.fromList(<int>[
          0x00, 0x40, // 16384 -> 0.5
          0x00, 0xC0, // -16384 -> -0.5
          0xFF, 0x7F, // 32767 -> ~1.0
          0x00, 0x80, // -32768 -> -1.0
        ]),
      );

      expect(frames, hasLength(1));
      expect(frames.single, <double>[0.5, -0.5, 32767 / 32768, -1.0]);
    });

    test('keeps a sample split across chunks', () {
      final assembler = Pcm16FrameAssembler(frameSize: 2);
      final first = assembler.add(Uint8List.fromList(<int>[0x00]));
      final second = assembler.add(
        Uint8List.fromList(<int>[0x40, 0x00, 0xC0]),
      );

      expect(first, isEmpty);
      expect(second, hasLength(1));
      expect(second.single, <double>[0.5, -0.5]);
    });

    test('emits several frames from one chunk', () {
      final assembler = Pcm16FrameAssembler(frameSize: 2);
      final frames = assembler.add(
        Uint8List.fromList(<int>[
          0x00, 0x40, // 0.5
          0x00, 0xC0, // -0.5
          0x00, 0x20, // 0.25
          0x00, 0xE0, // -0.25
        ]),
      );

      expect(frames, hasLength(2));
      expect(frames[0], <double>[0.5, -0.5]);
      expect(frames[1], <double>[0.25, -0.25]);
    });

    test('reset drops a partial frame and a pending byte', () {
      final assembler = Pcm16FrameAssembler(frameSize: 2);
      final partial = assembler.add(
        Uint8List.fromList(<int>[0x00, 0x40, 0x00]),
      );
      expect(partial, isEmpty);
      assembler.reset();

      final frames = assembler.add(
        Uint8List.fromList(<int>[0x00, 0xC0, 0x00, 0x20]),
      );

      expect(frames, hasLength(1));
      expect(frames.single, <double>[-0.5, 0.25]);
    });
  });
}
