import 'dart:async';

import 'package:return_assistant/core/result.dart';

import '../../domain/entity/return_draft.dart';
import '../../domain/interface/port/return_server.dart';
import '../../domain/interface/repository/draft_repository.dart';

/// 반납을 잃지 않게 휴대폰에 먼저 남기고 서버에 보낸다. 서버가 받아야 지운다.
/// 실패하면 기록이 남으므로 같은 반납으로 다시 부르면 된다.
class SubmitReturn {
  SubmitReturn({required this.server, required this.drafts});

  /// 답이 오지 않는 연결에 붙잡히면 다시 보낼 수도 없다.
  static const sendLimit = Duration(seconds: 10);

  final ReturnServer server;
  final DraftRepository drafts;

  bool _stopped = false;

  /// 새로 타면 부른다. 앞 반납이 새 주행의 기록을 지우지 못하게 한다.
  void stop() => _stopped = true;

  /// 그사이 [stop]했으면 null이다.
  Future<ReturnResult?> call(ReturnDraft draft) async {
    await drafts.save(draft);
    if (_stopped) return null;
    final result = await server
        .finish(draft)
        .timeout(sendLimit, onTimeout: () => const Failed(Failure.timedOut));
    if (_stopped) return null;
    // 휴대폰 저장소가 느려도 영수증은 바로 보인다.
    if (result is Ok) unawaited(drafts.clear());
    return result;
  }
}
