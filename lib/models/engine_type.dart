import 'package:flutter/material.dart';

enum EngineType {
  nativeStt,
  sherpaOnnx,
  mockSimulator,
}

extension EngineTypeExtension on EngineType {
  String get displayName {
    switch (this) {
      case EngineType.nativeStt:
        return 'Native STT (Android / iOS)';
      case EngineType.sherpaOnnx:
        return 'Sherpa-ONNX (Offline KWS)';
      case EngineType.mockSimulator:
        return 'Simulator Mode (Test Runner)';
    }
  }

  String get shortName {
    switch (this) {
      case EngineType.nativeStt:
        return 'Native STT';
      case EngineType.sherpaOnnx:
        return 'Sherpa-ONNX';
      case EngineType.mockSimulator:
        return 'Simulator';
    }
  }

  String get description {
    switch (this) {
      case EngineType.nativeStt:
        return 'Built-in OS speech recognition (Android SpeechRecognizer & Apple Speech)';
      case EngineType.sherpaOnnx:
        return 'Offline neural network keyword spotting engine';
      case EngineType.mockSimulator:
        return 'Simulate speech input without microphone permissions';
    }
  }

  IconData get icon {
    switch (this) {
      case EngineType.nativeStt:
        return Icons.phone_android;
      case EngineType.sherpaOnnx:
        return Icons.memory;
      case EngineType.mockSimulator:
        return Icons.science;
    }
  }

  Color get color {
    switch (this) {
      case EngineType.nativeStt:
        return const Color(0xFF00897B); // Teal
      case EngineType.sherpaOnnx:
        return const Color(0xFF6200EE); // Deep Purple
      case EngineType.mockSimulator:
        return const Color(0xFFF57C00); // Amber/Orange
    }
  }
}
