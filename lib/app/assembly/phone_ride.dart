import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../core/api_client.dart';
import '../../core/prefs_client.dart';
import '../../features/return/application/return_parts.dart';
import '../../features/return/domain/value_object/ride_status.dart';
import '../../features/return/domain/value_object/verdict.dart';
import '../../features/return/infrastructure/device/device_draft_repository.dart';
import '../../features/return/infrastructure/device/draft_client.dart';
import '../../features/return/infrastructure/device/device_late_photos.dart';
import '../../features/return/infrastructure/device/late_photo_client.dart';
import '../../features/return/infrastructure/device/phone_notice.dart';
import '../../features/return/infrastructure/device/phone_ride_display.dart';
import '../../features/return/infrastructure/dto/notice_dto.dart';
import '../../features/return/infrastructure/server/judge_client.dart';
import '../../features/return/infrastructure/server/late_photos.dart';
import '../../features/return/infrastructure/server/server_feedback.dart';
import '../../features/return/infrastructure/server/server_judge.dart';
import '../../features/return/infrastructure/server/server_notice.dart';
import '../../features/return/ui/labels.dart';
import '../fake_ride.dart';
import '../landing.dart';
import '../parking_log_link.dart';
import '../ride_memory.dart';

final _client = Provider((ref) => JudgeClient(ref.watch(apiClientProvider)));
final _latePhotos = Provider(
  (ref) => LatePhotos(
    ref.watch(_client),
    photos: DeviceLatePhotos(LatePhotoClient(ref.watch(prefsClientProvider))),
    drafts: ref.watch(draftRepositoryProvider),
    log: ref.watch(returnLogProvider),
  ),
);
final _feedback = Provider(
  (ref) => ServerFeedback(ref.watch(_client), late: ref.watch(_latePhotos)),
);

/// 아이폰 앱의 주행과 반납. 대여와 결제만 가짜 의존성을 쓴다.
final phoneRide = <Override>[
  answerFeedbackProvider.overrideWith((ref) => ref.watch(_feedback)),
  parkingJudgeProvider.overrideWith(
    (ref) => ServerJudge(
      ref.watch(_client),
      onAnswer: ref.watch(_feedback).show,
      late: ref.watch(_latePhotos),
    ),
  ),
  returnServerProvider.overrideWith(
    (ref) => ReportingServer(ref.watch(fakeRideProvider), ref.watch(_feedback)),
  ),
  draftRepositoryProvider.overrideWith(
    (ref) => DeviceDraftRepository(DraftClient(ref.watch(prefsClientProvider))),
  ),
  lastReturnProvider.overrideWith((ref) {
    final memory = ref.watch(rideMemoryProvider);
    return () => memory.returned;
  }),
  returnLogProvider.overrideWith(ParkingLogLink.new),
  rideDisplayProvider.overrideWithValue(PhoneRideDisplay(_rideWords)),
  deviceNoticeProvider.overrideWith((ref) {
    final phone = PhoneNotice(_noticeWords);
    return ServerNotice(
      ref.watch(_client),
      device: phone,
      address: phone.pushAddress,
      words: _noticeWords,
      link: const RideLanding().location,
    );
  }),
];

/// 화면 밖에서 쓰는 문구라 앱과 같은 방법으로 휴대폰의 언어를 고른다.
AppLocalizations _phoneWords() => lookupAppLocalizations(
  basicLocaleListResolution(
    PlatformDispatcher.instance.locales,
    AppLocalizations.supportedLocales,
  ),
);

NoticeWords _noticeWords(ParkingIssue issue) {
  final l10n = _phoneWords();
  return (title: l10n.issueTitle(issue), body: l10n.issueLate(issue));
}

RideWords _rideWords(RideStatus status) => _phoneWords().rideStatus(status);
