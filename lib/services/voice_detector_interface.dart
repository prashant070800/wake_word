import '../models/detection_event.dart';
import '../models/engine_type.dart';

typedef DetectionCallback = void Function(DetectionEvent event);
typedef PartialResultCallback = void Function(String partialText);
typedef StatusCallback = void Function(String status);
typedef ErrorCallback = void Function(String error);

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
  });

  Future<void> stopListening();

  void dispose();
}
