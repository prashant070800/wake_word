import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/detection_event.dart';
import '../models/engine_type.dart';
import '../services/mock_detector.dart';
import '../services/native_stt_detector.dart';
import '../services/sherpa_onnx_detector.dart';
import '../services/voice_detector_interface.dart';
import '../services/wake_word_matcher.dart';

class VoiceDetectionController extends ChangeNotifier {
  EngineType _selectedEngineType = EngineType.nativeStt;
  String _targetKeyword = 'humbl';
  
  bool _isListening = false;
  String _statusMessage = 'Idle (Select engine & tap start)';
  String _liveTranscript = '';
  String? _errorMessage;
  
  // Sound Energy & Voice Activity Tracking
  double _currentRawSoundLevel = -100.0;
  double _normalizedEnergy = 0.0;
  bool _hasSoundEnergy = false;
  double _energyThreshold = 0.15; // 15% normalized threshold
  bool _enableEnergyGating = true;

  // Similarity & Phonetic Matching Settings
  double _similarityThreshold = 0.75; // 75% similarity threshold
  MatchResult? _liveMatchResult;
  final WakeWordMatcher _matcher = const WakeWordMatcher();

  DetectionEvent? _lastDetection;
  bool _isTriggeredRecently = false;
  Timer? _triggerResetTimer;

  final List<DetectionEvent> _history = [];
  final List<String> _actionLogs = [];

  // Detector services
  late final NativeSttDetector _nativeSttDetector;
  late final SherpaOnnxDetector _sherpaOnnxDetector;
  late final MockDetector _mockDetector;

  VoiceDetectionController() {
    _nativeSttDetector = NativeSttDetector();
    _sherpaOnnxDetector = SherpaOnnxDetector();
    _mockDetector = MockDetector();
  }

  // Getters
  EngineType get selectedEngineType => _selectedEngineType;
  String get targetKeyword => _targetKeyword;
  bool get isListening => _isListening;
  String get statusMessage => _statusMessage;
  String get liveTranscript => _liveTranscript;
  String? get errorMessage => _errorMessage;
  
  double get currentRawSoundLevel => _currentRawSoundLevel;
  double get normalizedEnergy => _normalizedEnergy;
  bool get hasSoundEnergy => _hasSoundEnergy;
  double get energyThreshold => _energyThreshold;
  bool get enableEnergyGating => _enableEnergyGating;

  double get similarityThreshold => _similarityThreshold;
  MatchResult? get liveMatchResult => _liveMatchResult;
  WakeWordMatcher get matcher => _matcher;

  DetectionEvent? get lastDetection => _lastDetection;
  bool get isTriggeredRecently => _isTriggeredRecently;
  List<DetectionEvent> get history => List.unmodifiable(_history);
  List<String> get actionLogs => List.unmodifiable(_actionLogs);
  int get totalDetections => _history.length;

  VoiceDetectorService get _currentDetector {
    switch (_selectedEngineType) {
      case EngineType.nativeStt:
        return _nativeSttDetector;
      case EngineType.sherpaOnnx:
        return _sherpaOnnxDetector;
      case EngineType.mockSimulator:
        return _mockDetector;
    }
  }

  Future<void> setEngine(EngineType type) async {
    if (_selectedEngineType == type) return;

    if (_isListening) {
      await stopListening();
    }

    _selectedEngineType = type;
    _errorMessage = null;
    _statusMessage = 'Switched to ${type.shortName}. Ready to start.';
    notifyListeners();
  }

  void setTargetKeyword(String newKeyword) {
    final clean = newKeyword.trim().toLowerCase();
    if (clean.isEmpty || clean == _targetKeyword) return;

    _targetKeyword = clean;
    _liveMatchResult = null;
    if (_isListening) {
      stopListening().then((_) => startListening());
    }
    notifyListeners();
  }

  void setEnergyThreshold(double value) {
    _energyThreshold = value.clamp(0.01, 0.90);
    if (_isListening) {
      // Re-apply to active listener
      stopListening().then((_) => startListening());
    }
    notifyListeners();
  }

  void setSimilarityThreshold(double value) {
    _similarityThreshold = value.clamp(0.50, 0.99);
    notifyListeners();
  }

  void setEnableEnergyGating(bool enable) {
    _enableEnergyGating = enable;
    if (_isListening) {
      stopListening().then((_) => startListening());
    }
    notifyListeners();
  }

  Future<void> toggleListening() async {
    if (_isListening) {
      await stopListening();
    } else {
      await startListening();
    }
  }

  Future<void> startListening() async {
    _errorMessage = null;
    _statusMessage = 'Starting ${_selectedEngineType.shortName}...';
    _normalizedEnergy = 0.0;
    _hasSoundEnergy = false;
    _liveMatchResult = null;
    notifyListeners();

    try {
      await _currentDetector.startListening(
        keyword: _targetKeyword,
        energyThreshold: _energyThreshold,
        similarityThreshold: _similarityThreshold,
        enableEnergyGating: _enableEnergyGating,
        onDetected: _handleDetection,
        onPartialResult: (text) {
          _liveTranscript = text;
          if (text.isNotEmpty) {
            _liveMatchResult = _matcher.evaluate(
              transcript: text,
              targetKeyword: _targetKeyword,
              customThreshold: _similarityThreshold,
            );
          }
          notifyListeners();
        },
        onSoundLevel: (rawDb, normEnergy, isVoice) {
          _currentRawSoundLevel = rawDb;
          _normalizedEnergy = normEnergy;
          _hasSoundEnergy = isVoice;
          notifyListeners();
        },
        onStatusChanged: (status) {
          _statusMessage = status;
          _isListening = _currentDetector.isListening;
          notifyListeners();
        },
        onError: (error) {
          _errorMessage = error;
          _statusMessage = 'Error: $error';
          _isListening = false;
          notifyListeners();
        },
      );

      _isListening = true;
      _statusMessage = 'Listening for "$_targetKeyword" (Energy Gated: ${_enableEnergyGating ? 'ON' : 'OFF'})...';
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isListening = false;
      _statusMessage = 'Failed to start';
      notifyListeners();
    }
  }

  Future<void> stopListening() async {
    try {
      await _currentDetector.stopListening();
    } finally {
      _isListening = false;
      _statusMessage = 'Stopped';
      _liveTranscript = '';
      _normalizedEnergy = 0.0;
      _hasSoundEnergy = false;
      notifyListeners();
    }
  }

  void _handleDetection(DetectionEvent event) {
    // 1. Haptic feedback on device
    HapticFeedback.heavyImpact();

    // 2. Update state
    _lastDetection = event;
    _history.insert(0, event);
    _isTriggeredRecently = true;

    // 3. Trigger simulated action
    final action = 'Action #$_history.length: Dispatched trigger for "${event.detectedPhrase}" (Match: ${event.formattedSimilarity} • Energy: ${event.formattedEnergy}) at ${event.formattedTime}';
    _actionLogs.insert(0, action);

    notifyListeners();

    // 4. Auto-reset highlight after 2.5 seconds
    _triggerResetTimer?.cancel();
    _triggerResetTimer = Timer(const Duration(milliseconds: 2500), () {
      _isTriggeredRecently = false;
      notifyListeners();
    });
  }

  /// Manually simulate a detection event for testing
  void simulateDetection([String? phrase]) {
    final testPhrase = phrase ?? _targetKeyword;
    if (_selectedEngineType == EngineType.mockSimulator) {
      _mockDetector.triggerSimulation(testPhrase);
    } else if (_selectedEngineType == EngineType.sherpaOnnx) {
      _sherpaOnnxDetector.processDetection(phrase: testPhrase);
    } else {
      final matchResult = _matcher.evaluate(
        transcript: testPhrase,
        targetKeyword: _targetKeyword,
        customThreshold: _similarityThreshold,
      );

      final now = DateTime.now();
      _handleDetection(DetectionEvent(
        id: now.millisecondsSinceEpoch.toString(),
        timestamp: now,
        targetKeyword: _targetKeyword,
        detectedPhrase: matchResult.isMatch ? matchResult.matchedPhrase : testPhrase,
        fullTranscript: 'Manual test speech trigger: "$testPhrase"',
        engineName: _selectedEngineType.displayName,
        confidence: matchResult.isMatch ? matchResult.similarityScore : 0.95,
        similarityScore: matchResult.similarityScore,
        matchType: matchResult.matchType,
        soundEnergy: 0.92,
        isEnergyGated: true,
      ));
    }
  }

  void clearHistory() {
    _history.clear();
    _actionLogs.clear();
    _lastDetection = null;
    _isTriggeredRecently = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _triggerResetTimer?.cancel();
    _nativeSttDetector.dispose();
    _sherpaOnnxDetector.dispose();
    _mockDetector.dispose();
    super.dispose();
  }
}
