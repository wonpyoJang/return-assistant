import 'package:flutter/material.dart';

import '../data/demo_world.dart';
import '../domain/return_policy.dart';

/// 실제 앱에는 없는, 상황을 바꿔 보기 위한 조작판.
class ControlPanel extends StatelessWidget {
  const ControlPanel({
    required this.judge,
    required this.server,
    required this.stage,
    required this.appOpen,
    required this.onStage,
    required this.onChanged,
    required this.onToggleApp,
    required this.onNewRide,
    super.key,
  });

  final DemoJudge judge;
  final DemoServer server;
  final RolloutStage stage;
  final bool appOpen;
  final ValueChanged<RolloutStage> onStage;
  final VoidCallback onChanged;
  final VoidCallback onToggleApp;
  final VoidCallback onNewRide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '상황 바꿔 보기',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text('AI와 서버는 정해 둔 대로 답하는 가짜입니다.'),
        _Choices(
          title: '세운 모습',
          values: Scene.values,
          selected: judge.scene,
          label: (v) => v.label,
          onSelected: (v) {
            judge.scene = v;
            onChanged();
          },
        ),
        _Choices(
          title: 'AI 속도',
          values: const [false, true],
          selected: judge.slow,
          label: (slow) => slow ? '10초 걸림' : '1초',
          onSelected: (v) {
            judge.slow = v;
            onChanged();
          },
        ),
        _Choices(
          title: '통신',
          values: Network.values,
          selected: server.network,
          label: (v) => v.label,
          onSelected: (v) {
            server.network = v;
            onChanged();
          },
        ),
        _Choices(
          title: '출시 단계',
          values: RolloutStage.values,
          selected: stage,
          label: (v) => v.label,
          onSelected: onStage,
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onToggleApp,
                child: Text(appOpen ? '앱 끄기' : '앱 다시 켜기'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: onNewRide,
                child: const Text('새로 타기'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.title,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(label(value), overflow: TextOverflow.visible),
                  selected: value == selected,
                  onSelected: (_) => onSelected(value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
