import 'package:flutter/material.dart';
import '../controllers/voice_detection_controller.dart';
import '../widgets/detection_banner.dart';
import '../widgets/detection_history_list.dart';
import '../widgets/engine_selector_card.dart';
import '../widgets/live_status_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final VoiceDetectionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VoiceDetectionController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Icon(
                  Icons.multitrack_audio_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Wake Word Trigger',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.info_outline_rounded),
                tooltip: 'About Engines',
                onPressed: () => _showAboutDialog(context),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1.0),
              child: Divider(
                height: 1.0,
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Engine Selector & Target Keyword Card
                  EngineSelectorCard(controller: _controller),
                  const SizedBox(height: 12),

                  // 2. Detection Trigger Alert Banner (Shown on trigger)
                  DetectionBanner(controller: _controller),

                  // 3. Live Status & Mic Visualizer Card
                  LiveStatusCard(controller: _controller),
                  const SizedBox(height: 16),

                  // 4. Detection History Log
                  DetectionHistoryList(controller: _controller),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.sensors_rounded),
            SizedBox(width: 8),
            Text('Voice Detection Modes'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '1. Native STT (Android / iOS)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text(
                'Uses the built-in Android SpeechRecognizer / Apple SFSpeechRecognizer with continuous listening and phonetic matching for "humbl" and "humble".',
                style: TextStyle(fontSize: 13),
              ),
              SizedBox(height: 12),
              Text(
                '2. Sherpa-ONNX',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text(
                'Uses offline on-device neural network models from k2-fsa for embedded keyword spotting.',
                style: TextStyle(fontSize: 13),
              ),
              SizedBox(height: 12),
              Text(
                '3. Simulator Mode',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text(
                'Allows simulating detections directly without requiring a real microphone or emulator permissions.',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
