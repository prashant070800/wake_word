import 'package:flutter_test/flutter_test.dart';
import 'package:wake_word/controllers/voice_detection_controller.dart';
import 'package:wake_word/models/engine_type.dart';
import 'package:wake_word/services/wake_word_matcher.dart';

void main() {
  group('WakeWordMatcher Tests', () {
    late WakeWordMatcher matcher;

    setUp(() {
      matcher = const WakeWordMatcher(defaultSimilarityThreshold: 0.75);
    });

    test('Exact match "humbl"', () {
      final result = matcher.evaluate(transcript: 'humbl', targetKeyword: 'humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, 1.0);
    });

    test('Phonetic & Variation match "humble" with target "humbl"', () {
      final result = matcher.evaluate(transcript: 'humble', targetKeyword: 'humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, greaterThanOrEqualTo(0.85));
    });

    test('Match "hey humbl" with target "humbl"', () {
      final result = matcher.evaluate(transcript: 'hey humbl', targetKeyword: 'humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, greaterThanOrEqualTo(0.75));
    });

    test('Match "hey humble" with target "humbl"', () {
      final result = matcher.evaluate(transcript: 'hey humble', targetKeyword: 'humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, greaterThanOrEqualTo(0.75));
    });

    test('Match "humbel" (typo / acoustic variation) with target "humbl"', () {
      final result = matcher.evaluate(transcript: 'humbel', targetKeyword: 'humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, greaterThanOrEqualTo(0.80));
    });

    test('Match "hey humbl" with target "hey humbl"', () {
      final result = matcher.evaluate(transcript: 'hey humbl', targetKeyword: 'hey humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, 1.0);
    });

    test('Match "hey humble" with target "hey humbl"', () {
      final result = matcher.evaluate(transcript: 'hey humble', targetKeyword: 'hey humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, greaterThanOrEqualTo(0.85));
    });

    test('Match "humbl" with target "hey humbl"', () {
      final result = matcher.evaluate(transcript: 'humbl', targetKeyword: 'hey humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, greaterThanOrEqualTo(0.75));
    });

    test('Match punctuated strings "Hey, humble!" with target "humbl"', () {
      final result = matcher.evaluate(transcript: 'Hey, humble!', targetKeyword: 'humbl');
      expect(result.isMatch, isTrue);
      expect(result.similarityScore, greaterThanOrEqualTo(0.75));
    });

    test('Match embedded wake word in longer sentence', () {
      final result = matcher.evaluate(
        transcript: 'good morning hey humble can you help me with this',
        targetKeyword: 'humbl',
      );
      expect(result.isMatch, isTrue);
      expect(result.matchedPhrase.contains('humble') || result.matchedPhrase.contains('hey humble'), isTrue);
    });

    test('Reject unrelated words', () {
      final result = matcher.evaluate(
        transcript: 'the weather is nice today outside',
        targetKeyword: 'humbl',
      );
      expect(result.isMatch, isFalse);
    });

    test('Phonetic Metaphone equivalence for "humbl" and "humble"', () {
      final meta1 = WakeWordMatcher.computeMetaphone('humbl');
      final meta2 = WakeWordMatcher.computeMetaphone('humble');
      expect(meta1, equals(meta2));
      expect(meta1, equals('HMBL'));
    });

    test('Phonetic Soundex equivalence for "humbl" and "humble"', () {
      final soundex1 = WakeWordMatcher.computeSoundex('humbl');
      final soundex2 = WakeWordMatcher.computeSoundex('humble');
      expect(soundex1, equals(soundex2));
      expect(soundex1, equals('H514'));
    });

    test('Levenshtein distance calculation precision', () {
      expect(WakeWordMatcher.computeLevenshteinDistance('humbl', 'humble'), 1);
      expect(WakeWordMatcher.computeLevenshteinDistance('hey humbl', 'hey humble'), 1);
      expect(WakeWordMatcher.calculateSimilarity('humbl', 'humble'), closeTo(0.833, 0.01));
    });
  });

  group('VoiceDetectionController & Simulator Tests', () {
    testWidgets('Controller handles simulation trigger and logs detection event', (tester) async {
      final controller = VoiceDetectionController();
      await controller.setEngine(EngineType.mockSimulator);
      await controller.startListening();

      expect(controller.isListening, isTrue);
      expect(controller.history.isEmpty, isTrue);

      controller.simulateDetection('hey humble');

      expect(controller.history.isNotEmpty, isTrue);
      expect(controller.history.first.similarityScore, greaterThanOrEqualTo(0.75));
      expect(controller.lastDetection?.targetKeyword, equals('humbl'));

      await controller.stopListening();
      expect(controller.isListening, isFalse);
      controller.dispose();
    });
  });
}
