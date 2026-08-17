import 'dart:async';
import 'dart:math';
import '../models/detection_event.dart';
import '../models/engine_type.dart';
import 'voice_detector_interface.dart';
import 'wake_word_matcher.dart';

class MockDetector implements VoiceDetectorService {
  final WakeWordMatcher _matcher = const WakeWordMatcher();

  bool _isListening = false;
  String _targetKeyword = 'humbl';
  double _energyThreshold = 0.15;
  double _similarityThreshold = 0.75;
  bool _enableEnergyGating = true;

  DetectionCallback? _onDetected;
  PartialResultCallback? _onPartialResult;
  StatusCallback? _onStatusChanged;
  SoundLevelCallback? _onSoundLevel;
  Timer? _ambientEnergyTimer;

  final Random _random = Random();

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
    SoundLevelCallback? onSoundLevel,
    double energyThreshold = 0.15,
    double similarityThreshold = 0.75,
    bool enableEnergyGating = true,
  }) async {
    _targetKeyword = keyword.trim().toLowerCase();
    _onDetected = onDetected;
    _onPartialResult = onPartialResult;
    _onStatusChanged = onStatusChanged;
    _onSoundLevel = onSoundLevel;
    _energyThreshold = energyThreshold;
    _similarityThreshold = similarityThreshold;
    _enableEnergyGating = enableEnergyGating;
    _isListening = true;

    _onStatusChanged?.call('Listening (Simulator Mode • Energy Gate: ${(_energyThreshold * 100).toStringAsFixed(0)}%)...');
    _onPartialResult?.call('Tap a trigger preset (e.g. "hey humbl", "humble", "humbl") below');

    // Simulate subtle ambient background noise level
    _ambientEnergyTimer?.cancel();
    _ambientEnergyTimer = Timer.periodic(const Duration(milliseconds: 150), (_) {
      if (_isListening) {
        final ambientDb = -50.0 + (_random.nextDouble() * 8.0);
        final ambientEnergy = 0.04 + (_random.nextDouble() * 0.05);
        _onSoundLevel?.call(ambientDb, ambientEnergy, ambientEnergy >= _energyThreshold);
      }
    });
  }

  void triggerSimulation([String? phrase]) {
    if (!_isListening) return;

    final spokenPhrase = phrase ?? _targetKeyword;
    final simulatedDb = -12.0 + (_random.nextDouble() * 6.0);
    final simulatedEnergy = 0.78 + (_random.nextDouble() * 0.18);

    // 1. Emit sound energy burst
    _onSoundLevel?.call(simulatedDb, simulatedEnergy, true);
    _onPartialResult?.call('"... $spokenPhrase ..."');

    // 2. Check energy gating
    if (_enableEnergyGating && simulatedEnergy < _energyThreshold) {
      return;
    }

    // 3. Match keyword similarity
    final matchResult = _matcher.evaluate(
      transcript: spokenPhrase,
      targetKeyword: _targetKeyword,
      customThreshold: _similarityThreshold,
    );

    final now = DateTime.now();
    final event = DetectionEvent(
      id: now.millisecondsSinceEpoch.toString(),
      timestamp: now,
      targetKeyword: _targetKeyword,
      detectedPhrase: matchResult.isMatch ? matchResult.matchedPhrase : spokenPhrase,
      fullTranscript: 'User simulated speech: "$spokenPhrase"',
      engineName: name,
      confidence: matchResult.isMatch ? matchResult.similarityScore : 0.95,
      similarityScore: matchResult.similarityScore,
      matchType: matchResult.matchType,
      soundEnergy: simulatedEnergy,
      isEnergyGated: true,
    );

    _onDetected?.call(event);
  }

  @override
  Future<void> stopListening() async {
    _isListening = false;
    _ambientEnergyTimer?.cancel();
    _onSoundLevel?.call(-100.0, 0.0, false);
    _onStatusChanged?.call('Stopped');
  }

  @override
  void dispose() {
    _ambientEnergyTimer?.cancel();
    _isListening = false;
  }
}
