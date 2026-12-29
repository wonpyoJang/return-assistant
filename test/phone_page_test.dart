import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/phone_page.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/application/return_cubit.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/port/answer_feedback.dart';
import 'package:return_assistant/features/return/domain/port/draft_store.dart';
import 'package:return_assistant/features/return/domain/port/late_notice.dart';
import 'package:return_assistant/features/return/domain/value_object/server_answer.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/answer/notice_banner.dart';
import 'package:return_assistant/features/return/ui/return_view.dart';

import 'korean_app.dart';

class _Store implements DraftStore {
  ReturnDraft? saved;

  @override
  Future<ReturnDraft?> load() async => saved;

  @override
  Future<void> save(ReturnDraft draft) async => saved = draft;

  @override
  Future<void> clear() async => saved = null;
}

class _Feedback implements AnswerFeedback {
  final shown = StreamController<ServerAnswer?>.broadcast();
  final labels = <(String, bool)>[];
  Failure? problem;

  @override
  Stream<ServerAnswer?> get answers => shown.stream;

  @override
  Future<Failure?> connect() async => problem;

  @override
  Future<bool> label(String shotId, {required bool right}) async {
    labels.add((shotId, right));
    return true;
  }
}

class _Notice implements LateNotice {
  final calls = <String>[];

  @override
  void waitFor(String photoId) => calls.add('waitFor $photoId');

  @override
  void prepare() => calls.add('prepare');

  @override
  void finish(String photoId, {ParkingIssue? issue}) =>
      calls.add('finish $photoId ${issue?.name}');
}

void main() {
  final judge = FakeJudge()
    ..scene = Scene.tactile
    ..slow = true;
  late _Store store;
  late _Feedback feedback;
  late _Notice notice;
  late FakeServer ride;

  setUp(() {
    store = _Store();
    feedback = _Feedback();
    notice = _Notice();
    ride = FakeServer();
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      koreanApp(
        PhonePage(
          judge: judge,
          feedback: feedback,
          ride: ride,
          server: ride,
          store: store,
          notice: notice,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> returnLate(WidgetTester tester, String photoId) async {
    final cubit = tester.element(find.byType(ReturnView)).read<ReturnCubit>();
    await cubit.pressReturn();
    await cubit.closeGuide();
    unawaited(cubit.takePhoto(ParkingPhoto(photoId)));
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  }

  testWidgets('반납 뒤에 온 답을 배너와 기기 알림에 함께 넘긴다', (tester) async {
    await open(tester);
    await returnLate(tester, 'a');
    expect(find.text('반납 완료!'), findsOneWidget);
    expect(find.byType(NoticeBanner), findsNothing);
    expect(notice.calls, ['waitFor a', 'prepare']);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.byType(NoticeBanner), findsOneWidget);
    expect(notice.calls.last, 'finish a tactilePaving');
    expect((ride.charges, store.saved), (1, null));

    final again = find.text('확인');
    await tester.tap(find.text('확인했어요'));
    await tester.pump();
    await tester.ensureVisible(again);
    await tester.tap(again);
    await tester.pump();
    await returnLate(tester, 'b');
    expect(find.text('점자블록을 막고 있어요'), findsNothing, reason: '앞 반납의 문제다');
    expect(notice.calls, contains('waitFor b'));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('서버가 꺼져 있으면 알리고, 눌러서 다시 잇는다', (tester) async {
    feedback.problem = Failure.denied;
    await open(tester);
    final off = find.textContaining('서버에 연결 안 됨: 앱 토큰이 거절됨');
    expect(off, findsOneWidget);
    feedback.problem = null;
    await tester.tap(off);
    await tester.pumpAndSettle();
    expect(off, findsNothing);
  });

  testWidgets('AI의 답을 보이고 의견을 사진 번호와 함께 넘긴다', (tester) async {
    await open(tester);
    feedback.shown.add(const Judged('보도 위', seconds: 1.5, shotId: 'shot-1'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('보도 위'), findsOneWidget);
    await tester.tap(find.text('틀려요'));
    await tester.pump();
    expect(feedback.labels, [('shot-1', false)]);

    feedback.shown.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('보도 위'), findsNothing);
  });
}
