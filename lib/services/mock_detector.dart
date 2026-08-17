import 'dart:async';
import '../models/detection_event.dart';
import '../models/engine_type.dart';
import 'voice_detector_interface.dart';

class MockDetector implements VoiceDetectorService {
  bool _isListening = false;
  String _targetKeyword = 'humbl';
  DetectionCallback? _onDetected;
  PartialResultCallback? _onPartialResult;
  StatusCallback? _onStatusChanged;
  Timer? _timer;

  @override
  EngineType get engineType => EngineType.mockSimulator;

  @override
  String get name => 'Simulator Mode (Test Runner)';

  @override
  bool get isListening => _isListening;

  @override
  Future<bool> initialize() async => true;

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
    _isListening = true;

    _onStatusChanged?.call('Listening (Simulator Mode)...');
    _onPartialResult?.call('Say something or tap "Simulate Trigger"...');
  }

  void triggerSimulation([String? phrase]) {
    if (!_isListening) return;

    final word = phrase ?? _targetKeyword;
    _onPartialResult?.call('"... $word ..."');
    
    final now = DateTime.now();
    final event = DetectionEvent(
      id: now.millisecondsSinceEpoch.toString(),
      timestamp: now,
      targetKeyword: _targetKeyword,
      detectedPhrase: word,
      fullTranscript: 'Hello there, $word is spoken here',
      engineName: name,
      confidence: 0.99,
    );

    _onDetected?.call(event);
  }

  @override
  Future<void> stopListening() async {
    _isListening = false;
    _timer?.cancel();
    _onStatusChanged?.call('Stopped');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _isListening = false;
  }
}
