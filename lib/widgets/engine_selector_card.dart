import 'package:flutter/material.dart';
import '../controllers/voice_detection_controller.dart';
import '../models/engine_type.dart';

class EngineSelectorCard extends StatefulWidget {
  final VoiceDetectionController controller;

  const EngineSelectorCard({
    super.key,
    required this.controller,
  });

  @override
  State<EngineSelectorCard> createState() => _EngineSelectorCardState();
}

class _EngineSelectorCardState extends State<EngineSelectorCard> {
  bool _isAdvancedExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.controller;
    final selectedType = c.selectedEngineType;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Engine & Wake Word Target',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    _isAdvancedExpanded ? Icons.tune : Icons.tune_outlined,
                    size: 18,
                    color: _isAdvancedExpanded ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                  ),
                  tooltip: 'Adjust Energy & Similarity Thresholds',
                  onPressed: () {
                    setState(() {
                      _isAdvancedExpanded = !_isAdvancedExpanded;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Dropdown Selector Container
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<EngineType>(
                  isExpanded: true,
                  value: selectedType,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  items: EngineType.values.map((EngineType type) {
                    return DropdownMenuItem<EngineType>(
                      value: type,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: type.color.withValues(alpha: 0.15),
                            child: Icon(type.icon, size: 14, color: type.color),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              type.displayName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (EngineType? newType) {
                    if (newType != null) {
                      c.setEngine(newType);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Preset Target Keyword Chips
            Row(
              children: [
                Text(
                  'Target:',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildKeywordChip('humbl'),
                        const SizedBox(width: 6),
                        _buildKeywordChip('hey humbl'),
                        const SizedBox(width: 6),
                        _buildKeywordChip('humble'),
                        const SizedBox(width: 6),
                        _buildKeywordChip('hey humble'),
                        const SizedBox(width: 6),
                        ActionChip(
                          avatar: const Icon(Icons.edit, size: 12),
                          label: const Text('Custom', style: TextStyle(fontSize: 11)),
                          onPressed: () => _showKeywordDialog(context),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Expandable Energy & Similarity Sensitivity Settings
            if (_isAdvancedExpanded) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.sensors_rounded, size: 16, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Energy & Similarity Thresholds',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // 1. Energy Gating Toggle
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Energy Gating (VAD)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: const Text('Only run similarity match when speech sound energy is detected', style: TextStyle(fontSize: 11)),
                value: c.enableEnergyGating,
                onChanged: (val) => c.setEnableEnergyGating(val),
              ),

              // 2. Sound Energy Threshold Slider
              if (c.enableEnergyGating) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Sound Energy Gate Level:', style: theme.textTheme.bodySmall),
                    Text(
                      '${(c.energyThreshold * 100).toStringAsFixed(0)}% (Min sound level)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                    ),
                  ],
                ),
                Slider(
                  value: c.energyThreshold,
                  min: 0.05,
                  max: 0.50,
                  divisions: 9,
                  label: '${(c.energyThreshold * 100).toStringAsFixed(0)}%',
                  onChanged: (val) => c.setEnergyThreshold(val),
                ),
              ],

              // 3. Keyword Similarity Threshold Slider
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Fuzzy Similarity Threshold:', style: theme.textTheme.bodySmall),
                  Text(
                    '${(c.similarityThreshold * 100).toStringAsFixed(0)}% Match',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                  ),
                ],
              ),
              Slider(
                value: c.similarityThreshold,
                min: 0.60,
                max: 0.95,
                divisions: 7,
                label: '${(c.similarityThreshold * 100).toStringAsFixed(0)}%',
                onChanged: (val) => c.setSimilarityThreshold(val),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildKeywordChip(String keyword) {
    final theme = Theme.of(context);
    final isSelected = widget.controller.targetKeyword.toLowerCase() == keyword.toLowerCase();

    return FilterChip(
      selected: isSelected,
      label: Text(keyword),
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => widget.controller.setTargetKeyword(keyword),
      visualDensity: VisualDensity.compact,
      selectedColor: theme.colorScheme.primaryContainer,
      checkmarkColor: theme.colorScheme.onPrimaryContainer,
    );
  }

  void _showKeywordDialog(BuildContext context) {
    final textController = TextEditingController(text: widget.controller.targetKeyword);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Target Wake Word'),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Wake Word / Keyword',
            hintText: 'e.g. humbl, hey humbl, humble, alexa',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (textController.text.trim().isNotEmpty) {
                widget.controller.setTargetKeyword(textController.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
