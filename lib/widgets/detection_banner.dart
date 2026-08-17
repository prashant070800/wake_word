import 'package:flutter/material.dart';
import '../controllers/voice_detection_controller.dart';

class DetectionBanner extends StatelessWidget {
  final VoiceDetectionController controller;

  const DetectionBanner({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTriggered = controller.isTriggeredRecently;
    final lastEvent = controller.lastDetection;

    if (lastEvent == null && !isTriggered) {
      return const SizedBox.shrink();
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isTriggered
            ? Colors.green.shade700
            : theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTriggered ? Colors.greenAccent : theme.colorScheme.primary,
          width: isTriggered ? 2.0 : 1.0,
        ),
        boxShadow: isTriggered
            ? [
                BoxShadow(
                  color: Colors.green.withValues(alpha: 0.4),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isTriggered ? Colors.white : theme.colorScheme.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isTriggered ? Icons.check_circle_rounded : Icons.notifications_active_rounded,
              color: isTriggered ? Colors.green.shade800 : Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isTriggered ? 'WAKE WORD DETECTED!' : 'Last Triggered Word',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: isTriggered ? Colors.white : theme.colorScheme.primary,
                      ),
                    ),
                    const Spacer(),
                    if (lastEvent != null)
                      Text(
                        lastEvent.formattedTime,
                        style: TextStyle(
                          fontSize: 12,
                          color: isTriggered
                              ? Colors.white.withValues(alpha: 0.8)
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '"${lastEvent?.detectedPhrase ?? controller.targetKeyword}"',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isTriggered ? Colors.white : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                if (lastEvent != null) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isTriggered
                              ? Colors.black.withValues(alpha: 0.25)
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '🎯 Similarity: ${lastEvent.formattedSimilarity}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isTriggered ? Colors.white : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isTriggered
                              ? Colors.black.withValues(alpha: 0.25)
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '⚡ Energy: ${lastEvent.formattedEnergy}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isTriggered ? Colors.white : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isTriggered
                              ? Colors.black.withValues(alpha: 0.25)
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          lastEvent.matchType,
                          style: TextStyle(
                            fontSize: 10,
                            color: isTriggered ? Colors.white.withValues(alpha: 0.9) : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Engine: ${lastEvent.engineName} • Target: "${lastEvent.targetKeyword}"',
                    style: TextStyle(
                      fontSize: 11,
                      color: isTriggered
                          ? Colors.white.withValues(alpha: 0.9)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
