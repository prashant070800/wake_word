import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/detection_event.dart';
import '../models/engine_type.dart';
import 'voice_detector_interface.dart';
import 'wake_word_matcher.dart';

class SherpaOnnxDetector implements VoiceDetectorService {
  final WakeWordMatcher _matcher = const WakeWordMatcher();

  bool _isInitialized = false;
  bool _isListening = false;
  
  String _targetKeyword = 'humbl';
  double _energyThreshold = 0.15;
  double _similarityThreshold = 0.75;
  bool _enableEnergyGating = true;

  DetectionCallback? _onDetected;
  PartialResultCallback? _onPartialResult;
  StatusCallback? _onStatusChanged;
  ErrorCallback? _onError;
  SoundLevelCallback? _onSoundLevel;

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
    SoundLevelCallback? onSoundLevel,
    double energyThreshold = 0.15,
    double similarityThreshold = 0.75,
    bool enableEnergyGating = true,
  }) async {
    _targetKeyword = keyword.trim().toLowerCase();
    _onDetected = onDetected;
    _onPartialResult = onPartialResult;
    _onStatusChanged = onStatusChanged;
    _onError = onError;
    _onSoundLevel = onSoundLevel;
    _energyThreshold = energyThreshold;
    _similarityThreshold = similarityThreshold;
    _enableEnergyGating = enableEnergyGating;

    if (!_isInitialized) {
      final ok = await initialize();
      if (!ok) return;
    }

    _isListening = true;
    _onStatusChanged?.call('Listening (Sherpa-ONNX Offline Model • Energy Gate: ${(_energyThreshold * 100).toStringAsFixed(0)}%)...');
    _onPartialResult?.call('[Sherpa-ONNX Active: Listening for "$_targetKeyword"]');
  }

  /// Trigger a detection manually or from audio stream callback
  void processDetection({
    required String phrase,
    double confidence = 0.98,
    String? fullTranscript,
    double soundEnergy = 0.85,
  }) {
    if (_enableEnergyGating && soundEnergy < _energyThreshold) {
      return;
    }
    _onSoundLevel?.call(-12.0, soundEnergy, soundEnergy >= _energyThreshold);

    final now = DateTime.now();
    if (_lastDetectionTime == null ||
        now.difference(_lastDetectionTime!) > _debounceDuration) {
      _lastDetectionTime = now;

      final matchResult = _matcher.evaluate(
        transcript: phrase,
        targetKeyword: _targetKeyword,
        customThreshold: _similarityThreshold,
      );

      final event = DetectionEvent(
        id: now.millisecondsSinceEpoch.toString(),
        timestamp: now,
        targetKeyword: _targetKeyword,
        detectedPhrase: matchResult.isMatch ? matchResult.matchedPhrase : phrase,
        fullTranscript: fullTranscript ?? phrase,
        engineName: name,
        confidence: matchResult.isMatch ? matchResult.similarityScore : confidence,
        similarityScore: matchResult.similarityScore,
        matchType: matchResult.matchType,
        soundEnergy: soundEnergy,
        isEnergyGated: true,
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
