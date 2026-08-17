import 'package:intl/intl.dart';

class DetectionEvent {
  final String id;
  final DateTime timestamp;
  final String targetKeyword;
  final String detectedPhrase;
  final String fullTranscript;
  final String engineName;
  final double confidence;
  final double similarityScore;
  final String matchType;
  final double soundEnergy;
  final bool isEnergyGated;

  DetectionEvent({
    required this.id,
    required this.timestamp,
    required this.targetKeyword,
    required this.detectedPhrase,
    required this.fullTranscript,
    required this.engineName,
    this.confidence = 1.0,
    this.similarityScore = 1.0,
    this.matchType = 'Exact Match',
    this.soundEnergy = 0.8,
    this.isEnergyGated = true,
  });

  String get formattedTime => DateFormat('HH:mm:ss').format(timestamp);
  String get formattedDate => DateFormat('MMM dd, yyyy').format(timestamp);
  String get formattedSimilarity => '${(similarityScore * 100).toStringAsFixed(0)}%';
  String get formattedEnergy => '${(soundEnergy * 100).toStringAsFixed(0)}%';
}
