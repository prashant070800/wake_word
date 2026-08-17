import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/detection_event.dart';
import '../models/engine_type.dart';
import '../services/mock_detector.dart';
import '../services/native_stt_detector.dart';
import '../services/sherpa_onnx_detector.dart';
import '../services/voice_detector_interface.dart';

class VoiceDetectionController extends ChangeNotifier {
  EngineType _selectedEngineType = EngineType.nativeStt;
  String _targetKeyword = 'humbl';
  
  bool _isListening = false;
  String _statusMessage = 'Idle (Select engine & tap start)';
  String _liveTranscript = '';
  String? _errorMessage;
  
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
    if (_isListening) {
      // Restart listening with updated keyword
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
    notifyListeners();

    try {
      await _currentDetector.startListening(
        keyword: _targetKeyword,
        onDetected: _handleDetection,
        onPartialResult: (text) {
          _liveTranscript = text;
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
      _statusMessage = 'Listening for "$_targetKeyword"...';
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
    final action = 'Action #$_history.length: Dispatched trigger for "${event.targetKeyword}" at ${event.formattedTime}';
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
    if (_selectedEngineType == EngineType.mockSimulator) {
      _mockDetector.triggerSimulation(phrase);
    } else if (_selectedEngineType == EngineType.sherpaOnnx) {
      _sherpaOnnxDetector.processDetection(phrase: phrase ?? _targetKeyword);
    } else {
      final now = DateTime.now();
      _handleDetection(DetectionEvent(
        id: now.millisecondsSinceEpoch.toString(),
        timestamp: now,
        targetKeyword: _targetKeyword,
        detectedPhrase: phrase ?? _targetKeyword,
        fullTranscript: 'Manual test trigger for "$_targetKeyword"',
        engineName: _selectedEngineType.displayName,
        confidence: 1.0,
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
