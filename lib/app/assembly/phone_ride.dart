import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../../core/api_client.dart';
import '../../core/prefs_client.dart';
import '../../features/return/domain/value_object/verdict.dart';
import '../../features/return/infrastructure/device/device_draft_repository.dart';
import '../../features/return/infrastructure/device/draft_client.dart';
import '../../features/return/infrastructure/device/phone_notice.dart';
import '../../features/return/infrastructure/dto/notice_dto.dart';
import '../../features/return/infrastructure/fake/fake_world.dart';
import '../../features/return/infrastructure/server/judge_client.dart';
import '../../features/return/infrastructure/server/server_feedback.dart';
import '../../features/return/infrastructure/server/server_judge.dart';
import '../../features/return/infrastructure/server/server_notice.dart';
import '../../features/return/ui/labels.dart';
import '../phone_page.dart';
import '../splash.dart';

/// 아이폰 앱의 주행과 반납 화면. 대여와 결제만 가짜 부품을 쓴다.
/// 화면을 다시 그려도 하던 주행이 남도록 부품은 여기서 한 번만 만든다.
WidgetBuilder phoneRide(
  ApiClient api,
  PrefsClient prefs, {
  SplashMotion? splash,
}) {
  final client = JudgeClient(api);
  final feedback = ServerFeedback(client);
  final ride = FakeServer();
  final phone = PhoneNotice(_noticeWords);
  final page = PhonePage(
    splash: splash,
    judge: ServerJudge(client, onAnswer: feedback.show),
    feedback: feedback,
    ride: ride,
    server: ReportingServer(ride, feedback),
    drafts: DeviceDraftRepository(DraftClient(prefs)),
    notice: ServerNotice(
      client,
      device: phone,
      address: phone.pushAddress,
      words: _noticeWords,
    ),
  );
  return (_) => page;
}

/// 화면 밖에서 쓰는 문구라 앱과 같은 방법으로 기기의 언어를 고른다.
NoticeWords _noticeWords(ParkingIssue issue) {
  final l10n = lookupAppLocalizations(
    basicLocaleListResolution(
      PlatformDispatcher.instance.locales,
      AppLocalizations.supportedLocales,
    ),
  );
  return (title: l10n.issueTitle(issue), body: l10n.issueLate(issue));
}
