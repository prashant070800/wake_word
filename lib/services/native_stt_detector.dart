import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/detection_event.dart';
import '../models/engine_type.dart';
import 'voice_detector_interface.dart';

class NativeSttDetector implements VoiceDetectorService {
  final SpeechToText _speechToText = SpeechToText();
  
  bool _isInitialized = false;
  bool _isListening = false;
  bool _shouldKeepListening = false;
  
  String _targetKeyword = 'humbl';
  DetectionCallback? _onDetected;
  PartialResultCallback? _onPartialResult;
  StatusCallback? _onStatusChanged;
  ErrorCallback? _onError;

  DateTime? _lastDetectionTime;
  static const Duration _debounceDuration = Duration(milliseconds: 1800);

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
  }) async {
    _targetKeyword = keyword.trim().toLowerCase();
    _onDetected = onDetected;
    _onPartialResult = onPartialResult;
    _onStatusChanged = onStatusChanged;
    _onError = onError;
    _shouldKeepListening = true;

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
      _onStatusChanged?.call('Listening (Native OS Engine)...');

      await _speechToText.listen(
        onResult: _processSpeechResult,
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

  void _processSpeechResult(SpeechRecognitionResult result) {
    final rawWords = result.recognizedWords;
    _onPartialResult?.call(rawWords);

    if (rawWords.isEmpty) return;

    // Check if target keyword is detected
    if (_matchesKeyword(rawWords, _targetKeyword)) {
      final now = DateTime.now();
      if (_lastDetectionTime == null ||
          now.difference(_lastDetectionTime!) > _debounceDuration) {
        _lastDetectionTime = now;

        final event = DetectionEvent(
          id: now.millisecondsSinceEpoch.toString(),
          timestamp: now,
          targetKeyword: _targetKeyword,
          detectedPhrase: _extractMatchedSegment(rawWords, _targetKeyword),
          fullTranscript: rawWords,
          engineName: name,
          confidence: result.confidence > 0 ? result.confidence : 0.95,
        );

        _onDetected?.call(event);
      }
    }
  }

  bool _matchesKeyword(String transcript, String target) {
    final lower = transcript.toLowerCase();
    final clean = lower.replaceAll(RegExp(r'[^\w\s]'), '');
    final tokens = clean.split(RegExp(r'\s+'));

    // Acoustic / phonetic variations of "humbl"
    final variations = <String>{
      target,
      if (target == 'humbl') ...['humble', 'humbled', 'humbly', 'hum blue', 'humbel'],
    };

    for (final token in tokens) {
      if (variations.contains(token)) {
        return true;
      }
    }

    for (final variation in variations) {
      if (clean.contains(variation)) {
        return true;
      }
    }

    return false;
  }

  String _extractMatchedSegment(String transcript, String target) {
    final lower = transcript.toLowerCase();
    if (lower.contains('humble')) return 'humble';
    if (lower.contains('humbl')) return 'humbl';
    return target;
  }

  void _handleSpeechStatus(String status) {
    debugPrint('Native STT Status: $status');
    if (status == 'notListening' || status == 'done') {
      if (_shouldKeepListening) {
        // Continuous listening: auto-restart session
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_shouldKeepListening) {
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
    await _speechToText.stop();
    _onStatusChanged?.call('Stopped');
  }

  @override
  void dispose() {
    _shouldKeepListening = false;
    _speechToText.cancel();
  }
}
