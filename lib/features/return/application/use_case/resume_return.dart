import 'package:clock/clock.dart';

import '../../domain/entity/return_draft.dart';
import '../../domain/interface/repository/draft_repository.dart';

enum NextStep { send, shoot, giveUp }

/// 앱을 켤 때 끝내지 못한 반납이 있으면 어디서부터 이어 갈지 정한다.
class ResumeReturn {
  const ResumeReturn(this.drafts);

  final DraftRepository drafts;

  /// 이어 갈 반납이 없으면 null이다.
  Future<(ReturnDraft, NextStep)?> call() async {
    final draft = await drafts.load();
    if (draft == null) return null;
    // 다 찍은 반납은 요금을 멈춰 둔 시간이 지났어도 보낸다.
    if (draft.step == DraftStep.sending) return (draft, NextStep.send);
    if (draft.holdExpired(clock.now())) return (draft, NextStep.giveUp);
    return (draft, NextStep.shoot);
  }
}
