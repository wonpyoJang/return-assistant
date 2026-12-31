import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/domain/value_object/server_answer.dart';
import 'package:return_assistant/features/return/ui/answer/answer_bar.dart';

import 'korean_app.dart';

void main() {
  final sent = <(String, bool)>[];
  var works = true;

  Future<void> show(WidgetTester tester, ServerAnswer answer) {
    sent.clear();
    return tester.pumpWidget(
      koreanApp(
        Scaffold(
          body: AnswerBar(
            answer: answer,
            onOpinion: (id, {required right}) async {
              sent.add((id, right));
              return works;
            },
          ),
        ),
      ),
    );
  }

  testWidgets('저장에 실패하면 다시 누를 수 있다', (tester) async {
    works = false;
    await show(tester, const Judged('보도 위', seconds: 1.5, photoId: 'a'));
    await tester.tap(find.text('틀려요'));
    await tester.pump();
    expect(find.text('저장하지 못했어요'), findsOneWidget);

    works = true;
    await tester.tap(find.text('틀려요'));
    await tester.pump();
    expect(find.text('의견을 저장했어요'), findsOneWidget);
    expect(find.text('틀려요'), findsNothing);
    expect(sent, [('a', false), ('a', false)]);
  });

  testWidgets('기기가 없다는 답은 앱의 말로 보인다', (tester) async {
    await show(tester, const Judged(null, seconds: 4.4));
    expect(find.text('Gemini: 기기가 보이지 않음 (4.4초)'), findsOneWidget);
  });

  testWidgets('사진이 저장되지 않았으면 의견을 묻지 않는다', (tester) async {
    await show(tester, const Judged('보도 위', seconds: 1.5));
    expect(find.text('Gemini: 보도 위 (1.5초)'), findsOneWidget);
    expect(find.text('맞아요'), findsNothing);
  });

  testWidgets('AI가 답하지 못하면 오류 이름 없이 그렇다고만 보인다', (tester) async {
    await show(tester, const NotJudged());
    expect(find.text('AI가 답하지 못했어요'), findsOneWidget);
    expect(find.text('사진은 저장되지 않았어요'), findsNothing);
    expect(find.text('맞아요'), findsNothing);
  });

  testWidgets('서버의 답을 받지 못하면 까닭만 보인다', (tester) async {
    await show(tester, const NoReply(Failure.timedOut));
    expect(find.text('서버의 답을 받지 못함: 제때 답이 없음'), findsOneWidget);
    expect(find.text('사진은 저장되지 않았어요'), findsNothing);
    expect(find.text('맞아요'), findsNothing);
  });
}
