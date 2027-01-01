import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/core/theme.dart';
import 'package:return_assistant/features/return/application/state/return_notifier.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/camera/camera_frame.dart';
import 'package:return_assistant/features/return/ui/labels.dart';
import 'package:return_assistant/features/return/ui/return_view.dart';

/// 테스트가 정한 상태에 멈춰 있고, [show]로만 바뀐다.
class StillReturn extends ReturnNotifier {
  StillReturn(this._first);
  final ReturnState _first;

  @override
  ReturnState build() => _first;

  void show(ReturnState now) => state = now;
}

Widget withReturn(StillReturn still, Widget child) => ProviderScope(
  key: ObjectKey(still),
  overrides: [returnProvider.overrideWith(() => still)],
  child: child,
);

Widget app(
  Widget home, {
  Locale? locale,
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) => MaterialApp(
  theme: appTheme(brightness),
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

/// 화면이 다 바뀔 때까지 기다린다. 주행 화면의 시계가 계속 돌아
/// pumpAndSettle은 끝나지 않는다.
Future<void> settleScreen(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Widget view(
  ReturnState state, {
  DateTime? startedAt,
  ParkingIssue? lateIssue,
  StillReturn? still,
  Widget Function({required bool waiting})? scoreBar,
}) => withReturn(
  still ?? StillReturn(state),
  ReturnView(
    startedAt: startedAt ?? DateTime.now(),
    fareRule: FakeServer.fareRule,
    onReportFault: () {},
    onRideAgain: () {},
    lateIssue: lateIssue,
    scoreBar: scoreBar,
    camera: (step) => CameraFrame(
      viewfinder: const SizedBox(),
      secondsLeft: step.secondsLeft,
      covered: step.covered,
      onShoot: null,
      onCloseGuide: step.onCloseGuide,
      onCancel: step.onCancel,
    ),
  ),
);

const receipt = Receipt(minutes: 1234, fare: 1234500);
const discounted = Receipt(minutes: 13, fare: 1750, discount: 2700);
const waiting = Returned(
  receipt,
  review: ReviewReason.noAnswer,
  waiting: true,
  mayNotify: true,
);
final unsent = Unsent(
  ReturnDraft(returnId: 'return-1', pressedAt: DateTime(2027, 1, 1, 14, 32)),
  failure: Failure.unreachable,
  failures: 1,
);
final states = <ReturnState>[
  const Riding(stopped: StoppedReturn.timedOut),
  const Riding(stopped: StoppedReturn.cancelled),
  const ReadingGuide(),
  const Shooting(20),
  const Judging(),
  for (final issue in ParkingIssue.values) NeedsMove(issue, canSkip: true),
  const NeedsMove(
    ParkingIssue.tactilePaving,
    others: {ParkingIssue.crosswalk, ParkingIssue.road, ParkingIssue.fallen},
    canSkip: true,
  ),
  const Sending(),
  unsent,
  unsent.failed(Failure.conflict),
  unsent.resending().failed(Failure.unreachable),
  const Returned(discounted),
  for (final reason in ReviewReason.values) Returned(receipt, review: reason),
  waiting,
];

/// 큰 글자에서는 화면의 글에 보이지 않는 글자가 섞이므로 원래 글로 찾는다.
Finder findWords(Pattern words) => find.byWidgetPredicate(
  (shown) =>
      shown is Text &&
      (shown.semanticsLabel ?? shown.data ?? '').contains(words),
);
