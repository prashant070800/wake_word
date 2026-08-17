import 'package:flutter/material.dart';
import '../controllers/voice_detection_controller.dart';
import '../models/engine_type.dart';

class LiveStatusCard extends StatefulWidget {
  final VoiceDetectionController controller;

  const LiveStatusCard({
    super.key,
    required this.controller,
  });

  @override
  State<LiveStatusCard> createState() => _LiveStatusCardState();
}

class _LiveStatusCardState extends State<LiveStatusCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    if (widget.controller.isListening) {
      _animController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LiveStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller.isListening && !_animController.isAnimating) {
      _animController.repeat(reverse: true);
    } else if (!widget.controller.isListening && _animController.isAnimating) {
      _animController.stop();
      _animController.reset();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.controller;
    final isListening = c.isListening;
    final engineColor = c.selectedEngineType.color;
    final energy = c.normalizedEnergy;
    final energyThreshold = c.energyThreshold;
    final isVoiceActive = c.hasSoundEnergy || energy >= energyThreshold;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isListening
              ? engineColor.withValues(alpha: 0.6)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: isListening ? 1.8 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Center Pulse Animated Mic Button
            Center(
              child: GestureDetector(
                onTap: () => c.toggleListening(),
                child: AnimatedBuilder(
                  animation: _scaleAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: isListening ? _scaleAnimation.value : 1.0,
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isListening
                              ? (isVoiceActive ? Colors.green.shade600 : engineColor)
                              : theme.colorScheme.surfaceContainerHighest,
                          boxShadow: isListening
                              ? [
                                  BoxShadow(
                                    color: (isVoiceActive ? Colors.green : engineColor)
                                        .withValues(alpha: 0.45),
                                    blurRadius: isVoiceActive ? 26 : 18,
                                    spreadRadius: isVoiceActive ? 6 : 3,
                                  ),
                                ]
                              : null,
                        ),
                        child: Icon(
                          isListening
                              ? (isVoiceActive ? Icons.mic : Icons.graphic_eq_rounded)
                              : Icons.mic_none_rounded,
                          size: 40,
                          color: isListening
                              ? Colors.white
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Start/Stop Primary Button
            Center(
              child: FilledButton.icon(
                onPressed: () => c.toggleListening(),
                style: FilledButton.styleFrom(
                  backgroundColor: isListening ? Colors.red.shade600 : engineColor,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(
                  isListening ? Icons.stop_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(
                  isListening ? 'Stop Listening' : 'Start Voice Detection',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Status message badge
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isListening
                      ? engineColor.withValues(alpha: 0.1)
                      : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isListening
                            ? (isVoiceActive ? Colors.green : Colors.amber.shade700)
                            : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        c.statusMessage,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: isListening ? engineColor : theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (c.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                c.errorMessage!,
                style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],

            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 8),

            // 1. Live Sound Energy / Voice Activity Meter
            Row(
              children: [
                Icon(
                  Icons.speed_rounded,
                  size: 16,
                  color: isVoiceActive ? Colors.green : theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Sound Energy (VAD Gate)',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isVoiceActive
                        ? Colors.green.withValues(alpha: 0.15)
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    isVoiceActive
                        ? '🎤 Speech Detected (${(energy * 100).toStringAsFixed(0)}%)'
                        : '🔇 Silence / Below Gate (${(energy * 100).toStringAsFixed(0)}%)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isVoiceActive ? Colors.green.shade800 : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Energy Bar with Gate Marker
            LayoutBuilder(
              builder: (context, constraints) {
                final barWidth = constraints.maxWidth;
                return Stack(
                  children: [
                    Container(
                      height: 16,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: energy.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              colors: [
                                Colors.teal.shade400,
                                energy > 0.7
                                    ? Colors.green.shade600
                                    : (energy > 0.4 ? Colors.amber.shade500 : Colors.teal.shade600),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Threshold indicator line
                    Positioned(
                      left: (barWidth * energyThreshold).clamp(0.0, barWidth - 2),
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 2,
                        color: Colors.red.shade400,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '0% (Silence)',
                  style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
                ),
                Text(
                  'Gate: ${(energyThreshold * 100).toStringAsFixed(0)}% (Energy Required)',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.red.shade600),
                ),
                Text(
                  '100% (Loud)',
                  style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            // 2. Live Audio Transcript Box & Similarity Analysis
            Row(
              children: [
                Icon(
                  Icons.graphic_eq_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Live Speech & Similarity Matcher',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.liveTranscript.isNotEmpty
                        ? c.liveTranscript
                        : (isListening
                            ? 'Listening for speech energy... say "${c.targetKeyword}", "hey humbl", or "humble"'
                            : 'Microphone is inactive. Tap start to begin.'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle: c.liveTranscript.isEmpty ? FontStyle.italic : FontStyle.normal,
                      color: c.liveTranscript.isEmpty
                          ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7)
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  if (c.liveMatchResult != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.liveMatchResult!.isMatch
                            ? Colors.green.withValues(alpha: 0.15)
                            : Colors.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: c.liveMatchResult!.isMatch ? Colors.green : Colors.orange,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            c.liveMatchResult!.isMatch
                                ? Icons.check_circle_rounded
                                : Icons.sync_problem_rounded,
                            size: 14,
                            color: c.liveMatchResult!.isMatch ? Colors.green.shade800 : Colors.orange.shade800,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Similarity: ${(c.liveMatchResult!.similarityScore * 100).toStringAsFixed(0)}% • ${c.liveMatchResult!.matchType}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: c.liveMatchResult!.isMatch ? Colors.green.shade900 : Colors.orange.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 3. Quick Test Simulation Pills for Similarity & Variations
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Test:',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurfaceVariant),
                ),
                _buildTestChip(context, 'hey humbl', () => c.simulateDetection('hey humbl')),
                _buildTestChip(context, 'humbl', () => c.simulateDetection('humbl')),
                _buildTestChip(context, 'humble', () => c.simulateDetection('humble')),
                _buildTestChip(context, 'hey humble', () => c.simulateDetection('hey humble')),
                _buildTestChip(context, 'humbel', () => c.simulateDetection('humbel')),
                _buildTestChip(context, 'hello world', () => c.simulateDetection('hello world')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestChip(BuildContext context, String phrase, VoidCallback onTap) {
    final theme = Theme.of(context);
    return ActionChip(
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      avatar: const Icon(Icons.play_arrow_rounded, size: 12),
      label: Text(
        phrase,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
      backgroundColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
    );
  }
}
