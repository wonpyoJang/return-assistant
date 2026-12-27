import 'package:flutter/material.dart';

import '../data/server_judge.dart';

/// Gemini의 답을 보이고 맞았는지 묻는다. 정확도를 잴 자료가 된다.
class AnswerBar extends StatefulWidget {
  const AnswerBar({required this.answer, required this.onLabel, super.key});

  final ServerAnswer answer;
  final Future<bool> Function(String shotId, {required bool right}) onLabel;

  @override
  State<AnswerBar> createState() => _AnswerBarState();
}

class _AnswerBarState extends State<AnswerBar> {
  bool _sending = false;
  bool? _saved;

  Future<void> _label(String shotId, bool right) async {
    setState(() => _sending = true);
    final saved = await widget.onLabel(shotId, right: right);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _saved = saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shotId = widget.answer.shotId;
    return ListTile(
      dense: true,
      tileColor: const Color(0xFFE9EDEB),
      title: Text('Gemini: ${widget.answer.text}'),
      subtitle: switch ((shotId, _saved)) {
        (null, _) => const Text('사진은 저장되지 않았어요'),
        (_, true) => const Text('의견을 저장했어요'),
        (final id?, final saved) => Row(
          children: [
            Text(saved == false ? '저장하지 못했어요' : '판정이 맞나요?'),
            TextButton(
              onPressed: _sending ? null : () => _label(id, true),
              child: const Text('맞아요'),
            ),
            TextButton(
              onPressed: _sending ? null : () => _label(id, false),
              child: const Text('틀려요'),
            ),
          ],
        ),
      },
    );
  }
}
