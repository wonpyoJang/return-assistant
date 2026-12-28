import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/domain/parking_judge.dart';
import 'package:return_assistant/domain/return_policy.dart';
import 'package:return_assistant/domain/return_server.dart';
import 'package:return_assistant/l10n/labels.dart';
import 'package:return_assistant/return_cubit.dart';
import 'package:return_assistant/return_state.dart';
import 'package:return_assistant/ui/camera_frame.dart';
import 'package:return_assistant/ui/notice_banner.dart';
import 'package:return_assistant/ui/return_view.dart';

class StillCubit extends Cubit<ReturnState> implements ReturnCubit {
  StillCubit(super.state);

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

Widget app(Widget home, {Locale? locale, double textScale = 1}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(body: home),
);

Widget view(ReturnState state) => BlocProvider<ReturnCubit>.value(
  value: StillCubit(state),
  child: ReturnView(
    startedAt: DateTime.now(),
    onRideAgain: () {},
    camera: (secondsLeft, _) => CameraFrame(
      viewfinder: const SizedBox(),
      secondsLeft: secondsLeft,
      onShoot: null,
    ),
  ),
);

const receipt = Receipt(minutes: 1234, fare: 1234500);
final states = <ReturnState>[
  const Riding(timedOut: true),
  const ReadingGuide(),
  const Shooting(20),
  const Judging(),
  for (final issue in ParkingIssue.values) NeedsMove(issue, canSkip: true),
  const Sending(),
  const Sending(failures: 1),
  for (final reason in ReviewReason.values) Returned(receipt, review: reason),
];

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 좁은 화면과 큰 글자에서도 넘치지 않는다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final state in states) {
        await tester.pumpWidget(
          app(view(state), locale: locale, textScale: 1.3),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$state');
      }
      for (final issue in ParkingIssue.values) {
        await tester.pumpWidget(
          app(NoticeBanner(issue, onClose: () {}), locale: locale),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: issue.name);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final (device, title, fare) in [
    (const Locale('ko', 'KR'), '반납했어요', '1234분 이용 · 1,234,500원'),
    (const Locale('en', 'GB'), 'Ride ended', '1234 min · ₩1,234,500'),
    (const Locale('ja', 'JP'), 'Ride ended', '1234 min · ₩1,234,500'),
  ]) {
    testWidgets('기기 언어가 $device이면 「$title」로 보인다', (tester) async {
      tester.platformDispatcher.localesTestValue = [device];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(app(view(const Returned(receipt))));
      await tester.pump();
      expect(find.text(title), findsOneWidget);
      expect(find.text(fare), findsOneWidget);
    });
  }

  test('영어의 단수와 복수를 구분한다', () {
    final english = lookupAppLocalizations(const Locale('en'));
    expect(english.judgingBody(1), contains('within 1 second,'));
    expect(english.judgingBody(4), contains('within 4 seconds,'));
  });
}
