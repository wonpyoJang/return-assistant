import 'dart:async';

import 'package:riverpod/riverpod.dart';

import '../domain/interface/port/answer_feedback.dart';
import '../domain/interface/port/late_notice.dart';
import '../domain/interface/port/parking_judge.dart';
import '../domain/interface/port/return_log.dart';
import '../domain/interface/port/return_server.dart';
import '../domain/interface/port/ride_display.dart';
import '../domain/interface/repository/draft_repository.dart';
import '../domain/service/return_policy.dart';
import 'state/return_state.dart';

/// 반납이 쓰는 의존성. 진짜와 가짜 가운데 무엇을 쓸지는 `lib/app/`이 정한다.
final parkingJudgeProvider = Provider<ParkingJudge>(
  (_) => _missing('parkingJudgeProvider'),
);
final returnServerProvider = Provider<ReturnServer>(
  (_) => _missing('returnServerProvider'),
);
final draftRepositoryProvider = Provider<DraftRepository>(
  (_) => _missing('draftRepositoryProvider'),
);
final returnLogProvider = Provider<ReturnLog>(
  (_) => _missing('returnLogProvider'),
);
final deviceNoticeProvider = Provider<LateNotice>(
  (_) => _missing('deviceNoticeProvider'),
);

final rideDisplayProvider = Provider<RideDisplay>(
  (_) => _missing('rideDisplayProvider'),
);

/// AI의 답을 보여 주고 의견을 받는 앱에서만 쓴다. 웹 데모에는 없다.
final answerFeedbackProvider = Provider<AnswerFeedback>(
  (_) => _missing('answerFeedbackProvider'),
);

/// 물을 때마다 읽어, 반납하는 도중에 출시 단계가 바뀌어도 따른다.
final returnPolicyProvider = Provider<ReturnPolicy Function()>(
  (_) =>
      () => const ReturnPolicy(),
);

/// 앱이 꺼지기 전에 끝낸 반납. 새로 타면 없어지므로 물을 때마다 읽는다.
final lastReturnProvider = Provider<Returned? Function()>(
  (_) =>
      () => null,
);

/// 잡았지만 예상하지 못한 오류. 잡지 않은 오류와 같은 길로 보내 함께 남긴다.
final unexpectedErrorProvider = Provider<void Function(Object, StackTrace)>(
  (_) => Zone.current.handleUncaughtError,
);

Never _missing(String name) => throw StateError('$name에 부품을 넣어야 한다');
