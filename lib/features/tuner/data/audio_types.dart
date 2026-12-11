import 'dart:typed_data';

/// Result of a microphone permission request.
enum MicrophonePermission {
  /// Access is granted.
  granted,

  /// Access was denied but can be requested again.
  denied,

  /// The user must enable access in the system settings.
  permanentlyDenied,
}

/// One captured frame and the sample rate reported by the platform.
typedef AudioFrame = ({Float32List samples, int sampleRate});
