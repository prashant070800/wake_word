import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/detection_event.dart';
import '../models/engine_type.dart';
import 'voice_detector_interface.dart';
import 'wake_word_matcher.dart';

class NativeSttDetector implements VoiceDetectorService {
  final SpeechToText _speechToText = SpeechToText();
  final WakeWordMatcher _matcher = const WakeWordMatcher();

  bool _isInitialized = false;
  bool _isListening = false;
  bool _shouldKeepListening = false;

  String _targetKeyword = 'humbl';
  double _energyThreshold = 0.15;
  double _similarityThreshold = 0.75;
  bool _enableEnergyGating = true;

  DetectionCallback? _onDetected;
  PartialResultCallback? _onPartialResult;
  StatusCallback? _onStatusChanged;
  ErrorCallback? _onError;
  SoundLevelCallback? _onSoundLevel;

  DateTime? _lastDetectionTime;
  static const Duration _debounceDuration = Duration(milliseconds: 1800);

  double _currentRawLevel = -100.0;
  double _currentNormalizedEnergy = 0.0;
  double _peakEnergyInUtterance = 0.0;
  bool _hasSpokenEnergy = false;

  @override
  EngineType get engineType => EngineType.nativeStt;

  @override
  String get name => 'Native STT (Android / iOS)';

  @override
  bool get isListening => _isListening;

  @override
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    // Check & request microphone permission
    var micStatus = await Permission.microphone.status;
    if (!micStatus.isGranted) {
      micStatus = await Permission.microphone.request();
    }

    if (!micStatus.isGranted) {
      _onError?.call('Microphone permission denied.');
      return false;
    }

    try {
      _isInitialized = await _speechToText.initialize(
        onError: _handleSpeechError,
        onStatus: _handleSpeechStatus,
        debugLogging: kDebugMode,
      );
      return _isInitialized;
    } catch (e) {
      debugPrint('Native STT Init Error: $e');
      _onError?.call('Init error: $e');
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
    _shouldKeepListening = true;
    _peakEnergyInUtterance = 0.0;
    _hasSpokenEnergy = false;

    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        _onError?.call('Failed to initialize native speech recognition.');
        return;
      }
    }

    await _startNativeListeningSession();
  }

  Future<void> _startNativeListeningSession() async {
    if (!_shouldKeepListening) return;

    try {
      _isListening = true;
      _onStatusChanged?.call('Listening (Energy Gate: ${(_energyThreshold * 100).toStringAsFixed(0)}%)...');

      await _speechToText.listen(
        onResult: _processSpeechResult,
        onSoundLevelChange: _handleSoundLevelChange,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.confirmation,
          cancelOnError: false,
          partialResults: true,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      debugPrint('Error starting native listen session: $e');
      _onError?.call('Listen error: $e');
      _isListening = false;
    }
  }

  void _handleSoundLevelChange(double level) {
    _currentRawLevel = level;
    _currentNormalizedEnergy = _normalizeSoundLevel(level);

    if (_currentNormalizedEnergy > _peakEnergyInUtterance) {
      _peakEnergyInUtterance = _currentNormalizedEnergy;
    }

    final isVoiceActive = _currentNormalizedEnergy >= _energyThreshold;
    if (isVoiceActive) {
      _hasSpokenEnergy = true;
    }

    _onSoundLevel?.call(_currentRawLevel, _currentNormalizedEnergy, isVoiceActive);
  }

  /// Normalize diverse platform sound levels (dB or RMS) to [0.0, 1.0] range
  double _normalizeSoundLevel(double raw) {
    if (raw.isNaN || raw.isInfinite) return 0.0;

    // Decibel scale (negative, e.g. -60 dB to 0 dB or -80 to 0)
    if (raw < 0) {
      final clamped = raw.clamp(-60.0, 0.0);
      return ((clamped + 60.0) / 60.0).clamp(0.0, 1.0);
    }
    // RMS dB scale (e.g. 0 to 12 dB)
    if (raw <= 20.0) {
      return (raw / 12.0).clamp(0.0, 1.0);
    }
    // 0 to 100 scale
    return (raw / 100.0).clamp(0.0, 1.0);
  }

  void _processSpeechResult(SpeechRecognitionResult result) {
    final rawWords = result.recognizedWords;
    _onPartialResult?.call(rawWords);

    if (rawWords.isEmpty) return;

    // 1. Check Energy Gating: Only try to match word when sound energy is present
    final effectiveEnergy = max(_currentNormalizedEnergy, _peakEnergyInUtterance);
    final isEnergyMet = !_enableEnergyGating || effectiveEnergy >= _energyThreshold || _hasSpokenEnergy;

    if (!isEnergyMet) {
      debugPrint('Energy below threshold ($effectiveEnergy < $_energyThreshold). Skipping word match.');
      return;
    }

    // 2. Perform intelligent similarity matching for target keywords
    // e.g. matching "hey humbl", "humbl", "humble", "hey humble" with similarity score & phonetic analysis
    final matchResult = _matcher.evaluate(
      transcript: rawWords,
      targetKeyword: _targetKeyword,
      customThreshold: _similarityThreshold,
    );

    if (matchResult.isMatch) {
      final now = DateTime.now();
      if (_lastDetectionTime == null ||
          now.difference(_lastDetectionTime!) > _debounceDuration) {
        _lastDetectionTime = now;

        final event = DetectionEvent(
          id: now.millisecondsSinceEpoch.toString(),
          timestamp: now,
          targetKeyword: _targetKeyword,
          detectedPhrase: matchResult.matchedPhrase,
          fullTranscript: rawWords,
          engineName: name,
          confidence: result.confidence > 0 ? result.confidence : matchResult.similarityScore,
          similarityScore: matchResult.similarityScore,
          matchType: matchResult.matchType,
          soundEnergy: effectiveEnergy > 0 ? effectiveEnergy : 0.85,
          isEnergyGated: true,
        );

        // Reset peak energy for next utterance
        _peakEnergyInUtterance = 0.0;
        _hasSpokenEnergy = false;

        _onDetected?.call(event);
      }
    }
  }

  void _handleSpeechStatus(String status) {
    debugPrint('Native STT Status: $status');
    if (status == 'notListening' || status == 'done') {
      _currentNormalizedEnergy = 0.0;
      _onSoundLevel?.call(_currentRawLevel, 0.0, false);

      if (_shouldKeepListening) {
        // Continuous listening: auto-restart session
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_shouldKeepListening) {
            _peakEnergyInUtterance = 0.0;
            _hasSpokenEnergy = false;
            _startNativeListeningSession();
          }
        });
      } else {
        _isListening = false;
        _onStatusChanged?.call('Stopped');
      }
    } else if (status == 'listening') {
      _isListening = true;
      _onStatusChanged?.call('Listening...');
    }
  }

  void _handleSpeechError(SpeechRecognitionError errorNotification) {
    debugPrint('Native STT Error: ${errorNotification.errorMsg}');
    if (errorNotification.permanent) {
      _onError?.call(errorNotification.errorMsg);
    }

    // Attempt recovery if continuous listening is desired
    if (_shouldKeepListening) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (_shouldKeepListening) {
          _startNativeListeningSession();
        }
      });
    }
  }

  @override
  Future<void> stopListening() async {
    _shouldKeepListening = false;
    _isListening = false;
    _currentNormalizedEnergy = 0.0;
    _peakEnergyInUtterance = 0.0;
    _hasSpokenEnergy = false;
    _onSoundLevel?.call(-100.0, 0.0, false);
    await _speechToText.stop();
    _onStatusChanged?.call('Stopped');
  }

  @override
  void dispose() {
    _shouldKeepListening = false;
    _isListening = false;
    _speechToText.cancel();
  }
}
