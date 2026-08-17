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
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
        child: Column(
          children: [
            // Center Pulse Animated Mic Button
            GestureDetector(
              onTap: () => c.toggleListening(),
              child: AnimatedBuilder(
                animation: _scaleAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: isListening ? _scaleAnimation.value : 1.0,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isListening
                            ? engineColor
                            : theme.colorScheme.surfaceContainerHighest,
                        boxShadow: isListening
                            ? [
                                BoxShadow(
                                  color: engineColor.withValues(alpha: 0.4),
                                  blurRadius: 20,
                                  spreadRadius: 4,
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        isListening ? Icons.mic : Icons.mic_none_rounded,
                        size: 42,
                        color: isListening
                            ? Colors.white
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Start/Stop Primary Button
            FilledButton.icon(
              onPressed: () => c.toggleListening(),
              style: FilledButton.styleFrom(
                backgroundColor: isListening ? Colors.red.shade600 : engineColor,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
            const SizedBox(height: 12),

            // Status message badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                      color: isListening ? Colors.green : Colors.grey,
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

            if (c.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                c.errorMessage!,
                style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],

            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),

            // Live Audio Transcript Box
            Row(
              children: [
                Icon(
                  Icons.graphic_eq_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Live Speech Stream',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => c.simulateDetection(),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.bolt_rounded, size: 14),
                  label: const Text('Test Trigger', style: TextStyle(fontSize: 12)),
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
              child: Text(
                c.liveTranscript.isNotEmpty
                    ? c.liveTranscript
                    : (isListening
                        ? 'Listening for speech... say "${c.targetKeyword}"'
                        : 'Microphone is inactive. Tap start to begin.'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: c.liveTranscript.isEmpty ? FontStyle.italic : FontStyle.normal,
                  color: c.liveTranscript.isEmpty
                      ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7)
                      : theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
