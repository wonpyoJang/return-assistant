import 'dart:ui';

import 'package:flutter/material.dart';

import 'app/fault_report_page.dart';
import 'app/phone_page.dart';
import 'app/router.dart';
import 'core/api_client.dart';
import 'features/fault_report/infrastructure/fake/fake_fault_server.dart';
import 'features/fault_report/ui/shooting/fault_camera.dart';
import 'features/return/domain/value_object/verdict.dart';
import 'features/return/infrastructure/device/device_draft_store.dart';
import 'features/return/infrastructure/device/phone_notice.dart';
import 'features/return/infrastructure/dto/notice_dto.dart';
import 'features/return/infrastructure/fake/fake_world.dart';
import 'features/return/infrastructure/server/server_feedback.dart';
import 'features/return/infrastructure/server/server_judge.dart';
import 'features/return/infrastructure/server/server_notice.dart';
import 'features/return/ui/labels.dart';
import 'main.dart';

/// 저장소에 남지 않게 빌드할 때 넘긴다. 비밀 글자는 앱 파일에서 꺼낼 수
/// 있으므로 혼자 시험하는 앱에만 쓴다.
const _url = String.fromEnvironment('JUDGE_URL');
const _token = String.fromEnvironment('JUDGE_TOKEN');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!_url.startsWith('https://') || _token.isEmpty) {
    throw StateError('JUDGE_URL(https)과 JUDGE_TOKEN을 넘겨야 한다');
  }
  final api = ApiClient(Uri.parse(_url), token: _token);
  final feedback = ServerFeedback(api);
  final ride = FakeServer();
  final phone = PhoneNotice(_noticeWords);
  final page = PhonePage(
    judge: ServerJudge(api, onAnswer: feedback.show),
    feedback: feedback,
    ride: ride,
    server: ReportingServer(ride, feedback),
    store: DeviceDraftStore(),
    notice: ServerNotice(
      api,
      device: phone,
      address: phone.pushAddress,
      words: _noticeWords,
    ),
  );
  final faults = FakeFaultServer();
  runApp(
    ReturnAssistantApp(
      router: appRouter(
        ride: (_) => page,
        faultReport: (_) => FaultReportPage(
          server: faults,
          camera: (step) => FaultCamera(step: step),
        ),
      ),
    ),
  );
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
