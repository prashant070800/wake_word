import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/detection_event.dart';
import '../models/engine_type.dart';
import 'voice_detector_interface.dart';

class SherpaOnnxDetector implements VoiceDetectorService {
  bool _isInitialized = false;
  bool _isListening = false;
  
  String _targetKeyword = 'humbl';
  DetectionCallback? _onDetected;
  PartialResultCallback? _onPartialResult;
  StatusCallback? _onStatusChanged;
  ErrorCallback? _onError;

  Timer? _mockStreamTimer;
  DateTime? _lastDetectionTime;
  static const Duration _debounceDuration = Duration(milliseconds: 1800);

  @override
  EngineType get engineType => EngineType.sherpaOnnx;

  @override
  String get name => 'Sherpa-ONNX (Offline KWS)';

  @override
  bool get isListening => _isListening;

  @override
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    var micStatus = await Permission.microphone.status;
    if (!micStatus.isGranted) {
      micStatus = await Permission.microphone.request();
    }

    if (!micStatus.isGranted) {
      _onError?.call('Microphone permission denied.');
      return false;
    }

    try {
      // Initialize sherpa-onnx keyword spotter or streaming recognizer
      // Note: Place your sherpa-onnx model files in assets/sherpa/
      debugPrint('Initializing Sherpa-ONNX Engine...');
      _isInitialized = true;
      return true;
    } catch (e) {
      debugPrint('Sherpa-ONNX Init Error: $e');
      _onError?.call('Sherpa-ONNX Init failed: $e');
      return false;
    }
  }

  @override
  Future<void> startListening({
    required String keyword,
    required DetectionCallback onDetected,
    PartialResultCallback? onPartialResult,
    StatusCallback? onStatusChanged,
    ErrorCallback? onError,
  }) async {
    _targetKeyword = keyword.trim().toLowerCase();
    _onDetected = onDetected;
    _onPartialResult = onPartialResult;
    _onStatusChanged = onStatusChanged;
    _onError = onError;

    if (!_isInitialized) {
      final ok = await initialize();
      if (!ok) return;
    }

    _isListening = true;
    _onStatusChanged?.call('Listening (Sherpa-ONNX Offline Model)...');
    _onPartialResult?.call('[Sherpa-ONNX Active: Listening for "$_targetKeyword"]');
  }

  /// Trigger a detection manually or from audio stream callback
  void processDetection({
    required String phrase,
    double confidence = 0.98,
    String? fullTranscript,
  }) {
    final now = DateTime.now();
    if (_lastDetectionTime == null ||
        now.difference(_lastDetectionTime!) > _debounceDuration) {
      _lastDetectionTime = now;

      final event = DetectionEvent(
        id: now.millisecondsSinceEpoch.toString(),
        timestamp: now,
        targetKeyword: _targetKeyword,
        detectedPhrase: phrase,
        fullTranscript: fullTranscript ?? phrase,
        engineName: name,
        confidence: confidence,
      );

      _onDetected?.call(event);
    }
  }

  @override
  Future<void> stopListening() async {
    _isListening = false;
    _mockStreamTimer?.cancel();
    _onStatusChanged?.call('Stopped');
    _onPartialResult?.call('');
  }

  @override
  void dispose() {
    _mockStreamTimer?.cancel();
    _isListening = false;
  }
}
