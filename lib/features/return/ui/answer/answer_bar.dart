import 'package:flutter/material.dart';

import '../../domain/value_object/server_answer.dart';
import '../labels.dart';
import 'package:return_assistant/design/design.dart';

/// Gemini의 답을 보이고 맞았는지 묻는다. 정확도를 잴 자료가 된다.
class AnswerBar extends StatefulWidget {
  const AnswerBar({required this.answer, required this.onOpinion, super.key});

  final ServerAnswer answer;
  final Future<bool> Function(String photoId, {required bool right}) onOpinion;

  @override
  State<AnswerBar> createState() => _AnswerBarState();
}

class _AnswerBarState extends State<AnswerBar> {
  bool _sending = false;
  bool? _saved;

  Future<void> _sendOpinion(String photoId, bool right) async {
    setState(() => _sending = true);
    final saved = await widget.onOpinion(photoId, right: right);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _saved = saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final answer = widget.answer;
    final photoId = answer.photoId;
    return ListTile(
      dense: true,
      tileColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      title: Text(switch (answer) {
        Judged(:final where, :final seconds) => l10n.answerJudged(
          where ?? l10n.answerNoVehicle,
          seconds,
        ),
        NotJudged() => l10n.answerMissing,
        NoReply(:final problem) => l10n.answerNoReply(l10n.failure(problem)),
      }),
      subtitle: switch ((photoId, _saved)) {
        _ when answer is! Judged => null,
        (null, _) => Text(l10n.answerNotSaved),
        (_, true) => Text(l10n.opinionSaved),
        (final id?, final saved) => Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(saved == false ? l10n.opinionFailed : l10n.answerAsk),
            QuietButton(
              l10n.answerRight,
              onPressed: _sending ? null : () => _sendOpinion(id, true),
            ),
            QuietButton(
              l10n.answerWrong,
              onPressed: _sending ? null : () => _sendOpinion(id, false),
            ),
          ],
        ),
      },
    );
  }
}
