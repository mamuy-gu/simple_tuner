import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import 'audio_types.dart';
import 'frame_processor.dart';
import 'frame_processor_base.dart';

export 'audio_types.dart';

/// Thrown when the microphone cannot be started.
final class AudioInputException implements Exception {
  const new(
    this.message, {
    this.permissionDenied = false,
    this.permanentlyDenied = false,
  });

  /// Human readable reason.
  final String message;

  /// Whether the failure is caused by a missing permission.
  final bool permissionDenied;

  /// Whether the user must grant the permission in the system settings.
  final bool permanentlyDenied;

  @override
  String toString() => message;
}

/// Minimal audio source used by the tuner BLoC.
abstract interface class TunerAudioSource {
  /// Normalized frames of `frameSize` samples each.
  Stream<AudioFrame> get frames;

  /// Requests microphone access.
  Future<MicrophonePermission> requestPermission();

  /// Whether platform noise suppression is enabled.
  bool get noiseSuppressionEnabled;

  /// Starts capture.
  Future<void> start();

  /// Enables or disables platform noise suppression.
  ///
  /// Restarts capture when it is already running.
  Future<void> setNoiseSuppression(bool enabled);

  /// Stops capture.
  Future<void> stop();
}

/// Captures microphone audio as normalized 32-bit float frames.
///
/// On web, call [start] or [requestPermission] from a user gesture: the browser
/// opens the microphone prompt only inside that call stack.
final class AudioInputService implements TunerAudioSource {
  new({
    AudioRecorder? recorder,
    this._frameSize = 8192,
    this._requestedSampleRate = 44100,
  }) : _recorder = recorder ?? AudioRecorder(),
       _sampleRate = _requestedSampleRate;

  final AudioRecorder _recorder;
  final int _frameSize;
  final int _requestedSampleRate;
  final _frames = StreamController<AudioFrame>.broadcast();

  int _sampleRate;
  var _noiseSuppressionEnabled = false;
  FrameProcessor? _processor;
  StreamSubscription<Uint8List>? _subscription;
  StreamSubscription<Float32List>? _processorSubscription;
  var _recorderStarted = false;

  /// Normalized frames of `frameSize` samples each.
  @override
  Stream<AudioFrame> get frames => _frames.stream;

  /// Sample rate currently reported by the platform.
  int get sampleRate => _sampleRate;

  /// Whether capture is running.
  bool get isRunning => _recorderStarted;

  /// Whether platform noise suppression is enabled.
  @override
  bool get noiseSuppressionEnabled => _noiseSuppressionEnabled;

  /// Requests microphone access.
  @override
  Future<MicrophonePermission> requestPermission() async {
    if (kIsWeb) {
      try {
        final granted = await _recorder.hasPermission();
        return granted ? .granted : .denied;
      } on Object {
        return .denied;
      }
    }

    final status = await Permission.microphone.status;
    if (status.isGranted) {
      return .granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return .permanentlyDenied;
    }

    final requested = await Permission.microphone.request();
    if (requested.isGranted) {
      return .granted;
    }
    if (requested.isPermanentlyDenied || requested.isRestricted) {
      return .permanentlyDenied;
    }
    return .denied;
  }

  /// Starts capture. Must be called from a user gesture on web.
  @override
  Future<void> start() async {
    if (_recorderStarted) {
      return;
    }

    final permission = await requestPermission();
    if (permission != .granted) {
      throw AudioInputException(
        'Microphone permission is not granted',
        permissionDenied: true,
        permanentlyDenied: permission == .permanentlyDenied,
      );
    }

    await _startCapture();
  }

  /// Enables or disables platform noise suppression.
  @override
  Future<void> setNoiseSuppression(bool enabled) async {
    if (_noiseSuppressionEnabled == enabled) {
      return;
    }

    _noiseSuppressionEnabled = enabled;
    if (!_recorderStarted) {
      return;
    }

    await _cleanup();
    await _startCapture();
  }

  /// Stops capture and releases the worker.
  @override
  Future<void> stop() => _cleanup();

  Future<void> _startCapture() async {
    final processor = createFrameProcessor(frameSize: _frameSize);
    _processor = processor;
    try {
      await _recorder.setOnConfigChanged(_onConfigChanged);
      await processor.start();
      _processorSubscription = processor.frames.listen((samples) {
        _frames.add((samples: samples, sampleRate: _sampleRate));
      });

      final stream = await _recorder.startStream(
        RecordConfig(
          encoder: .pcm16bits,
          sampleRate: _requestedSampleRate,
          numChannels: 1,
          streamBufferSize: _frameSize,
          noiseSuppress: _noiseSuppressionEnabled,
        ),
      );
      _recorderStarted = true;
      _subscription = stream.listen(
        processor.add,
        onError: _onStreamError,
        cancelOnError: false,
      );
    } on Object catch (error) {
      await _cleanup();
      throw AudioInputException('Failed to start microphone: $error');
    }
  }

  /// Stops capture and disposes the recorder.
  Future<void> dispose() async {
    await _cleanup();
    await _recorder.dispose();
    await _frames.close();
  }

  Future<void> _cleanup() async {
    await _subscription?.cancel();
    _subscription = null;
    await _processorSubscription?.cancel();
    _processorSubscription = null;

    try {
      if (_recorderStarted) {
        _recorderStarted = false;
        await _recorder.stop();
      }
    } finally {
      await _processor?.dispose();
      _processor = null;
      await _recorder.setOnConfigChanged(null);
    }
  }

  void _onConfigChanged(RecordConfig config) {
    if (config.sampleRate > 0) {
      _sampleRate = config.sampleRate;
    }
    if (kDebugMode) {
      debugPrint('[tuner] effective sampleRate=${config.sampleRate}');
    }
  }

  void _onStreamError(
    Object error,
    StackTrace stackTrace,
  ) {
    _frames.addError(error, stackTrace);
  }
}
