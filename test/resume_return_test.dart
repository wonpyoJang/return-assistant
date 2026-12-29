import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/features/return/application/use_case/resume_return.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/infrastructure/device/device_draft_repository.dart';
import 'package:return_assistant/features/return/infrastructure/device/draft_client.dart';

import 'memory_prefs.dart';

void main() {
  final pressedAt = DateTime.utc(2026, 12, 30);
  final shooting = ReturnDraft(returnId: 'first', pressedAt: pressedAt);
  final sending = shooting.sending(photoId: 'photo');

  Future<(ReturnDraft, NextStep)?> resume(ReturnDraft? draft, Duration later) {
    final drafts = DeviceDraftRepository(
      DraftClient(PrefsClient(prefs: MemoryPrefs())),
    );
    return withClock(Clock.fixed(pressedAt.add(later)), () async {
      if (draft != null) await drafts.save(draft);
      return ResumeReturn(drafts)();
    });
  }

  test('남은 반납이 없으면 이어 가지 않는다', () async {
    expect(await resume(null, Duration.zero), isNull);
  });

  for (final (name, draft, seconds, next) in [
    ('3분 안이면 촬영부터 이어 간다', shooting, 179, NextStep.shoot),
    ('3분이 지나면 그만둔다', shooting, 180, NextStep.giveUp),
    ('다 찍은 반납은 하루가 지나도 보낸다', sending, 86400, NextStep.send),
  ]) {
    test(name, () async {
      expect(await resume(draft, Duration(seconds: seconds)), (draft, next));
    });
  }
}
