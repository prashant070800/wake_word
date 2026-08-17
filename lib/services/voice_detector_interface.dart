import '../models/detection_event.dart';
import '../models/engine_type.dart';

typedef DetectionCallback = void Function(DetectionEvent event);
typedef PartialResultCallback = void Function(String partialText);
typedef StatusCallback = void Function(String status);
typedef ErrorCallback = void Function(String error);
typedef SoundLevelCallback = void Function(double rawLevel, double normalizedEnergy, bool isVoiceActive);

abstract class VoiceDetectorService {
  EngineType get engineType;
  String get name;
  bool get isListening;

  Future<bool> initialize();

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
  });

  Future<void> stopListening();

  void dispose();
}
