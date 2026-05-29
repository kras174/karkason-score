import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/performance/performance_metrics.dart';
import '../application/photo_scoring_controller.dart';
import '../domain/photo_pipeline_models.dart';

class PhotoScoringPage extends ConsumerWidget {
  const PhotoScoringPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final PhotoScoringState state = ref.watch(photoScoringControllerProvider);
    final PhotoScoringController controller = ref.read(
      photoScoringControllerProvider.notifier,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 24),
      children: <Widget>[
        Text(
          'Фото-анализ',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        Text('Статус: ${_pipelineStatusLabel(state.status)}'),
        if (state.modelName != null) Text('Модель: ${state.modelName}'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            Chip(
              avatar: const Icon(Icons.memory, size: 18),
              label: Text(state.modelName ?? 'Тест-модель'),
            ),
            const Chip(
              avatar: Icon(Icons.tune, size: 18),
              label: Text('Корректировка доступна'),
            ),
            Chip(
              avatar: const Icon(Icons.timer, size: 18),
              label: Text('${state.performanceSamples.length} метрик'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: state.status == PhotoPipelineStatus.running
              ? null
              : controller.runPipeline,
          icon: const Icon(Icons.camera_alt),
          label: const Text('Сфотографировать и анализировать'),
        ),
        if (state.error != null) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: theme.colorScheme.errorContainer.withValues(alpha: 0.45),
            ),
            child: Text(
              state.error!,
              style: TextStyle(color: theme.colorScheme.onErrorContainer),
            ),
          ),
        ],
        if (state.pipelineSteps.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            'Этапы обработки (OpenCV)',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          ...state.pipelineSteps.map(
            (String step) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('- $step'),
            ),
          ),
        ],
        if (state.performanceSamples.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            'Метрики задержки',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          ...state.performanceSamples.map(_metricTile),
        ],
        const SizedBox(height: 18),
        Text(
          'Корректировка результатов',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 6),
        if (state.detectedItems.isEmpty)
          const Text('Нет данных. Сначала запустите анализ.')
        else
          ...state.detectedItems.map(
            (DetectedBoardItem item) => _DetectedItemCard(
              item: item,
              onChanged: ({
                String? label,
                int? ownerPlayer,
                double? confidence,
              }) {
                controller.updateDetectedItem(
                  itemId: item.id,
                  label: label,
                  ownerPlayer: ownerPlayer,
                  confidence: confidence,
                );
              },
              onRemove: () => controller.removeDetectedItem(item.id),
            ),
          ),
      ],
    );
  }

  Widget _metricTile(PerformanceSample sample) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(sample.name),
        subtitle: sample.metadata.isEmpty ? null : Text(sample.metadata.toString()),
        trailing: Text('${sample.elapsedMs}ms'),
      ),
    );
  }
}

class _DetectedItemCard extends StatefulWidget {
  const _DetectedItemCard({
    required this.item,
    required this.onChanged,
    required this.onRemove,
  });

  final DetectedBoardItem item;
  final void Function({
    String? label,
    int? ownerPlayer,
    double? confidence,
  }) onChanged;
  final VoidCallback onRemove;

  @override
  State<_DetectedItemCard> createState() => _DetectedItemCardState();
}

class _DetectedItemCardState extends State<_DetectedItemCard> {
  late TextEditingController _labelController;
  late TextEditingController _playerController;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.item.label);
    _playerController = TextEditingController(
      text: widget.item.ownerPlayer.toString(),
    );
  }

  @override
  void didUpdateWidget(covariant _DetectedItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.label != widget.item.label) {
      _labelController.text = widget.item.label;
      _playerController.text = widget.item.ownerPlayer.toString();
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    _playerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double confidence = widget.item.confidence.clamp(0.0, 1.0);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('ID: ${widget.item.id}'),
            const SizedBox(height: 6),
            TextField(
              controller: _labelController,
              decoration: const InputDecoration(labelText: 'Метка объекта'),
              onChanged: (String value) => widget.onChanged(label: value),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _playerController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Владелец'),
              onChanged: (String value) {
                final int? parsed = int.tryParse(value);
                if (parsed != null) {
                  widget.onChanged(ownerPlayer: parsed);
                }
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Уверенность: ${(confidence * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _confidenceColor(confidence),
              ),
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: confidence,
              borderRadius: BorderRadius.circular(6),
              minHeight: 8,
              valueColor: AlwaysStoppedAnimation<Color>(_confidenceColor(confidence)),
            ),
            const SizedBox(height: 8),
            Slider(
              value: confidence,
              min: 0,
              max: 1,
              divisions: 20,
              label: confidence.toStringAsFixed(2),
              onChanged: (double value) => widget.onChanged(confidence: value),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: widget.onRemove,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Удалить'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _pipelineStatusLabel(PhotoPipelineStatus status) {
  switch (status) {
    case PhotoPipelineStatus.idle:
      return 'ожидание';
    case PhotoPipelineStatus.running:
      return 'выполняется';
    case PhotoPipelineStatus.readyForCorrection:
      return 'готово к проверке';
    case PhotoPipelineStatus.failed:
      return 'ошибка';
  }
}

Color _confidenceColor(double confidence) {
  if (confidence >= 0.8) {
    return const Color(0xFF2E7D32);
  }
  if (confidence >= 0.55) {
    return const Color(0xFFF9A825);
  }
  return const Color(0xFFC62828);
}
