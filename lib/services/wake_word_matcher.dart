import 'dart:math';

/// Result of a wake word match attempt
class MatchResult {
  final bool isMatch;
  final String matchedPhrase;
  final String targetKeyword;
  final double similarityScore;
  final String matchType;
  final String? phoneticCodeSpoken;
  final String? phoneticCodeTarget;

  const MatchResult({
    required this.isMatch,
    required this.matchedPhrase,
    required this.targetKeyword,
    required this.similarityScore,
    required this.matchType,
    this.phoneticCodeSpoken,
    this.phoneticCodeTarget,
  });

  static const MatchResult noMatch = MatchResult(
    isMatch: false,
    matchedPhrase: '',
    targetKeyword: '',
    similarityScore: 0.0,
    matchType: 'No Match',
  );

  @override
  String toString() {
    return 'MatchResult(isMatch: $isMatch, phrase: "$matchedPhrase", score: ${(similarityScore * 100).toStringAsFixed(1)}%, type: $matchType)';
  }
}

/// Robust Wake Word & Similarity Matcher
/// Supports Levenshtein distance, Soundex/Metaphone phonetic equivalence,
/// prefix expansions (e.g. "hey", "hi", "ok"), and sliding-window multi-word token scanning.
class WakeWordMatcher {
  /// Default similarity threshold for fuzzy matching (0.0 to 1.0)
  final double defaultSimilarityThreshold;

  const WakeWordMatcher({
    this.defaultSimilarityThreshold = 0.75,
  });

  /// Evaluate if the transcript contains a match for [targetKeyword]
  MatchResult evaluate({
    required String transcript,
    required String targetKeyword,
    double? customThreshold,
    bool debugLog = false,
  }) {
    final threshold = customThreshold ?? defaultSimilarityThreshold;
    final cleanTranscript = _cleanString(transcript);
    final cleanTarget = _cleanString(targetKeyword);

    if (cleanTranscript.isEmpty || cleanTarget.isEmpty) {
      return MatchResult.noMatch;
    }

    // 1. Direct Full Transcript Match
    final fullExactSim = calculateSimilarity(cleanTranscript, cleanTarget);
    if (fullExactSim >= 0.99) {
      return MatchResult(
        isMatch: true,
        matchedPhrase: cleanTranscript,
        targetKeyword: cleanTarget,
        similarityScore: 1.0,
        matchType: 'Exact Match (100%)',
        phoneticCodeSpoken: computeMetaphone(cleanTranscript),
        phoneticCodeTarget: computeMetaphone(cleanTarget),
      );
    }

    // 2. Direct Known Phonetic/Acoustic Variations check
    final targetVariations = _generateVariations(cleanTarget);
    for (final variation in targetVariations) {
      if (cleanTranscript == variation) {
        return MatchResult(
          isMatch: true,
          matchedPhrase: cleanTranscript,
          targetKeyword: cleanTarget,
          similarityScore: 0.98,
          matchType: 'Known Acoustic Variation ("$variation")',
          phoneticCodeSpoken: computeMetaphone(cleanTranscript),
          phoneticCodeTarget: computeMetaphone(cleanTarget),
        );
      }
    }

    // 3. Sliding Window Token Matching (1-word, 2-word, 3-word n-grams)
    final tokens = cleanTranscript.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return MatchResult.noMatch;

    MatchResult bestCandidate = MatchResult.noMatch;
    double highestScore = 0.0;

    final targetWordCount = cleanTarget.split(RegExp(r'\s+')).length;
    final minWindow = 1;
    final maxWindow = min(tokens.length, max(targetWordCount + 1, 3));

    for (int windowSize = minWindow; windowSize <= maxWindow; windowSize++) {
      for (int i = 0; i <= tokens.length - windowSize; i++) {
        final candidatePhrase = tokens.sublist(i, i + windowSize).join(' ');

        // Check against cleanTarget and all target variations
        final targetsToTest = {cleanTarget, ...targetVariations};

        for (final testTarget in targetsToTest) {
          // A. String Similarity (Levenshtein)
          final simScore = calculateSimilarity(candidatePhrase, testTarget);

          // B. Phonetic Similarity (Metaphone / Soundex)
          final metaSpoken = computeMetaphone(candidatePhrase);
          final metaTarget = computeMetaphone(testTarget);
          final isPhoneticMatch = metaSpoken.isNotEmpty && metaSpoken == metaTarget;
          final soundexSpoken = computeSoundex(candidatePhrase);
          final soundexTarget = computeSoundex(testTarget);
          final isSoundexMatch = soundexSpoken.isNotEmpty && soundexSpoken == soundexTarget;

          // Effective similarity score calculation
          double effectiveScore = simScore;
          String matchType = 'Fuzzy Similarity (${(simScore * 100).toStringAsFixed(0)}%)';

          if (simScore >= 0.99) {
            effectiveScore = 1.0;
            matchType = 'Exact Word Match';
          } else if (isPhoneticMatch) {
            // Boost score for phonetic match (e.g. humbl == humble)
            effectiveScore = max(simScore, 0.95);
            matchType = 'Phonetic Match [Metaphone: $metaSpoken]';
          } else if (isSoundexMatch) {
            effectiveScore = max(simScore, 0.90);
            matchType = 'Phonetic Match [Soundex: $soundexSpoken]';
          }

          if (effectiveScore > highestScore) {
            highestScore = effectiveScore;
            bestCandidate = MatchResult(
              isMatch: effectiveScore >= threshold,
              matchedPhrase: candidatePhrase,
              targetKeyword: cleanTarget,
              similarityScore: effectiveScore,
              matchType: matchType,
              phoneticCodeSpoken: metaSpoken,
              phoneticCodeTarget: metaTarget,
            );
          }
        }
      }
    }

    if (bestCandidate.similarityScore >= threshold) {
      return bestCandidate;
    }

    // 4. Substring containment check as final fallback
    for (final variation in targetVariations) {
      if (cleanTranscript.contains(variation)) {
        return MatchResult(
          isMatch: true,
          matchedPhrase: variation,
          targetKeyword: cleanTarget,
          similarityScore: 0.88,
          matchType: 'Phrase Substring Match ("$variation")',
          phoneticCodeSpoken: computeMetaphone(variation),
          phoneticCodeTarget: computeMetaphone(cleanTarget),
        );
      }
    }

    return bestCandidate;
  }

  /// Generate known acoustic & phonetic variations for common wake words
  Set<String> _generateVariations(String keyword) {
    final variations = <String>{keyword};
    final lower = keyword.toLowerCase();

    // Specific enhancements for 'humbl' / 'humble' / 'hey humbl'
    if (lower == 'humbl' || lower == 'humble' || lower == 'humbel') {
      variations.addAll([
        'humbl',
        'humble',
        'humbel',
        'humbly',
        'humbled',
        'hum blue',
        'hey humbl',
        'hey humble',
        'hey humbel',
        'he humbl',
        'he humble',
        'hay humbl',
        'hay humble',
        'hi humbl',
        'hi humble',
      ]);
    } else if (lower == 'hey humbl' || lower == 'hey humble' || lower == 'hey humbel') {
      variations.addAll([
        'hey humbl',
        'hey humble',
        'hey humbel',
        'he humbl',
        'he humble',
        'hay humbl',
        'hay humble',
        'hi humbl',
        'hi humble',
        'humbl',
        'humble',
        'humbel',
        'ok humbl',
        'okay humble',
      ]);
    } else {
      // Generic prefix variations: "hey <word>", "hi <word>", "ok <word>"
      if (lower.startsWith('hey ') || lower.startsWith('hi ') || lower.startsWith('ok ')) {
        final coreWord = lower.replaceFirst(RegExp(r'^(hey|hi|ok|okay)\s+'), '');
        variations.add(coreWord);
        variations.add('hey $coreWord');
        variations.add('hi $coreWord');
      } else {
        variations.add('hey $lower');
        variations.add('hi $lower');
      }
    }

    return variations;
  }

  /// Clean string of special chars and normalize spaces
  static String _cleanString(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Levenshtein Distance & Normalized Similarity calculation (0.0 to 1.0)
  static double calculateSimilarity(String s1, String s2) {
    final a = _cleanString(s1);
    final b = _cleanString(s2);

    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;

    final maxLen = max(a.length, b.length);
    final distance = computeLevenshteinDistance(a, b);
    return ((maxLen - distance) / maxLen).clamp(0.0, 1.0);
  }

  /// Levenshtein Edit Distance algorithm
  static int computeLevenshteinDistance(String s1, String s2) {
    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    List<int> v0 = List<int>.generate(s2.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(s2.length + 1, 0);

    for (int i = 0; i < s1.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < s2.length; j++) {
        final cost = (s1[i] == s2[j]) ? 0 : 1;
        v1[j + 1] = min(v1[j] + 1, min(v0[j + 1] + 1, v0[j] + cost));
      }
      for (int j = 0; j <= s2.length; j++) {
        v0[j] = v1[j];
      }
    }

    return v1[s2.length];
  }

  /// Simplified Metaphone Phonetic algorithm for English wake words
  /// Returns phonetic representation string (e.g. "humbl" -> "HMBL", "humble" -> "HMBL")
  static String computeMetaphone(String input) {
    final clean = _cleanString(input);
    if (clean.isEmpty) return '';

    final words = clean.split(' ');
    final results = <String>[];

    for (final rawWord in words) {
      if (rawWord.isEmpty) continue;
      String w = rawWord.toUpperCase();

      // Drop non-alpha
      w = w.replaceAll(RegExp(r'[^A-Z]'), '');
      if (w.isEmpty) continue;

      // Drop initial silent letters: KN, GN, PN, WR, PS
      if (w.startsWith('KN') || w.startsWith('GN') || w.startsWith('PN') || w.startsWith('WR') || w.startsWith('PS')) {
        w = w.substring(1);
      }
      // Initial X -> S
      if (w.startsWith('X')) {
        w = 'S${w.substring(1)}';
      }

      final buffer = StringBuffer();
      final len = w.length;

      for (int i = 0; i < len; i++) {
        final c = w[i];
        final prev = i > 0 ? w[i - 1] : '';
        final next = i + 1 < len ? w[i + 1] : '';
        final nextNext = i + 2 < len ? w[i + 2] : '';

        // Drop duplicate adjacent letters (except C)
        if (c == prev && c != 'C') continue;

        // Vowels are preserved only at the start
        if ('AEIOUY'.contains(c)) {
          if (i == 0) buffer.write(c);
          continue;
        }

        switch (c) {
          case 'B':
            // Silent B after M at end: "CLIMB", "DUMB"
            if (prev == 'M' && i == len - 1) break;
            buffer.write('B');
            break;
          case 'C':
            if (next == 'H') {
              buffer.write('X');
            } else if ('EIY'.contains(next)) {
              buffer.write('S');
            } else {
              buffer.write('K');
            }
            break;
          case 'D':
            if (next == 'G' && 'EIY'.contains(nextNext)) {
              buffer.write('J');
            } else {
              buffer.write('T');
            }
            break;
          case 'G':
            if (next == 'H' && i + 2 == len) break; // Silent GH
            if ('EIY'.contains(next)) {
              buffer.write('J');
            } else {
              buffer.write('K');
            }
            break;
          case 'H':
            if ('AEIOUY'.contains(next) && (prev.isEmpty || !'CSPTG'.contains(prev))) {
              buffer.write('H');
            }
            break;
          case 'J':
            buffer.write('J');
            break;
          case 'K':
            if (prev != 'C') buffer.write('K');
            break;
          case 'L':
            buffer.write('L');
            break;
          case 'M':
            buffer.write('M');
            break;
          case 'N':
            buffer.write('N');
            break;
          case 'P':
            if (next == 'H') {
              buffer.write('F');
            } else {
              buffer.write('P');
            }
            break;
          case 'Q':
            buffer.write('K');
            break;
          case 'R':
            buffer.write('R');
            break;
          case 'S':
            if (next == 'H') {
              buffer.write('X');
            } else {
              buffer.write('S');
            }
            break;
          case 'T':
            if (next == 'H') {
              buffer.write('0');
            } else if (next == 'I' && 'AO'.contains(nextNext)) {
              buffer.write('X');
            } else {
              buffer.write('T');
            }
            break;
          case 'V':
            buffer.write('F');
            break;
          case 'W':
          case 'Y':
            if ('AEIOU'.contains(next)) buffer.write(c);
            break;
          case 'X':
            buffer.write('KS');
            break;
          case 'Z':
            buffer.write('S');
            break;
        }
      }

      final code = buffer.toString();
      if (code.isNotEmpty) {
        results.add(code);
      }
    }

    return results.join(' ');
  }

  /// Traditional Soundex Phonetic algorithm (e.g. "humbl" -> "H514", "humble" -> "H514")
  static String computeSoundex(String input) {
    final clean = _cleanString(input);
    if (clean.isEmpty) return '';

    final words = clean.split(' ');
    final results = <String>[];

    for (final rawWord in words) {
      if (rawWord.isEmpty) continue;
      final w = rawWord.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
      if (w.isEmpty) continue;

      final firstChar = w[0];
      final buffer = StringBuffer(firstChar);

      String getCode(String char) {
        if ('BFPV'.contains(char)) return '1';
        if ('CGJKQSXZ'.contains(char)) return '2';
        if ('DT'.contains(char)) return '3';
        if ('L' == char) return '4';
        if ('MN'.contains(char)) return '5';
        if ('R' == char) return '6';
        return '0';
      }

      String lastCode = getCode(firstChar);

      for (int i = 1; i < w.length; i++) {
        final code = getCode(w[i]);
        if (code != '0' && code != lastCode) {
          buffer.write(code);
          lastCode = code;
          if (buffer.length == 4) break;
        } else if (code != '0') {
          lastCode = code;
        } else if ('HW'.contains(w[i])) {
          // H and W don't reset lastCode
        } else {
          lastCode = '0';
        }
      }

      while (buffer.length < 4) {
        buffer.write('0');
      }

      results.add(buffer.toString());
    }

    return results.join(' ');
  }
}
