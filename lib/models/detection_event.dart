import 'package:intl/intl.dart';

class DetectionEvent {
  final String id;
  final DateTime timestamp;
  final String targetKeyword;
  final String detectedPhrase;
  final String fullTranscript;
  final String engineName;
  final double confidence;

  DetectionEvent({
    required this.id,
    required this.timestamp,
    required this.targetKeyword,
    required this.detectedPhrase,
    required this.fullTranscript,
    required this.engineName,
    this.confidence = 1.0,
  });

  String get formattedTime => DateFormat('HH:mm:ss').format(timestamp);
  String get formattedDate => DateFormat('MMM dd, yyyy').format(timestamp);
}
