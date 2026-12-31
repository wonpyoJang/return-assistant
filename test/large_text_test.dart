import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/components/amount_row.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/features/fault_report/ui/shooting/no_camera.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/ui/answer/notice_banner.dart';
import 'package:return_assistant/features/return/ui/labels.dart';
import 'package:return_assistant/features/return/ui/return_view.dart';

import 'screens.dart';

/// 넘치지 않는 것을 넘어, 저시력인 사람이 쓸 수 있는지 본다.
void main() {
  Future<void> show(
    WidgetTester tester,
    Widget screen, {
    double textScale = 3.1,
    Size size = const Size(393, 852),
    Locale locale = const Locale('ko'),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(screen, locale: locale, textScale: textScale));
    await tester.pump();
    addTearDown(() => tester.pumpWidget(const SizedBox()));
  }

  double shownSize(WidgetTester tester, String text) {
    final words = tester.widget<RichText>(
      find.descendant(of: findWords(text), matching: find.byType(RichText)),
    );
    return words.textScaler.scale(words.text.style!.fontSize!);
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final size in const [Size(320, 568), Size(393, 852)]) {
      testWidgets('$locale $size: 주행 종료하기가 스크롤하지 않아도 보인다', (tester) async {
        for (final stopped in [null, ...StoppedReturn.values]) {
          await show(
            tester,
            view(Riding(stopped: stopped)),
            size: size,
            locale: locale,
          );
          expect(tester.takeException(), isNull);
          final button = find.byType(FilledButton);
          expect(button.hitTestable(), findsOneWidget, reason: '$stopped');
          expect(tester.getRect(button).bottom, lessThanOrEqualTo(size.height));
        }
      });
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final size in const [Size(320, 568), Size(393, 759), Size(667, 375)]) {
      testWidgets('$locale $size: 할 일은 모두 스크롤하지 않아도 보인다', (tester) async {
        final buttons = find.byWidgetPredicate(
          (shown) => shown is FilledButton || shown is TextButton,
        );
        for (final (screen, count) in [
          for (final issue in ParkingIssue.values)
            (view(NeedsMove(issue, canSkip: true)), 2),
          (view(const Sending(failures: 1)), 1),
          (view(const ReadingGuide()), 2),
          (NoticeBanner(ParkingIssue.tactilePaving, onClose: () {}), 1),
          (NoCamera(onClose: () {}), 1),
        ]) {
          await show(tester, screen, size: size, locale: locale);
          expect(tester.takeException(), isNull);
          expect(buttons, findsNWidgets(count));
          for (final button in buttons.evaluate()) {
            final place = tester.getRect(find.byWidget(button.widget));
            expect(place.top, greaterThanOrEqualTo(0));
            expect(
              place.bottom,
              lessThanOrEqualTo(size.height),
              reason: '$screen $place',
            );
          }
        }
      });
    }
  }

  testWidgets('이용 중에 아래에 더 있다는 막대가 늘 보인다', (tester) async {
    await show(tester, view(const Riding()));
    final bar = tester.widget<RawScrollbar>(find.byType(RawScrollbar));
    expect(bar.thumbVisibility, isTrue);
    await show(tester, view(const Riding()), textScale: 1);
    expect(find.byType(RawScrollbar), findsNothing);
  });

  testWidgets('시간이 지나 돌아왔다는 말이 맨 위에 보인다', (tester) async {
    await show(tester, view(const Riding(stopped: StoppedReturn.timedOut)));
    final said = tester.getRect(findWords('시간이 지나'));
    expect(said.top, lessThan(tester.getRect(findWords('이용 중')).top));
    expect(said.bottom, lessThan(852));
  });

  testWidgets('함께 고칠 문제와 요금 안내를 이어 붙이지 않는다', (tester) async {
    await show(
      tester,
      view(
        const NeedsMove(
          ParkingIssue.tactilePaving,
          others: {ParkingIssue.road},
          canSkip: true,
        ),
      ),
    );
    final others = tester.getRect(findWords(RegExp(r'차도$')));
    expect(others.bottom, lessThan(tester.getRect(findWords('옮기는 동안')).top));
  });

  testWidgets('금액은 두 줄로 끊지 않는다', (tester) async {
    const row = AmountRow('총 결제 금액', '1,234,500원', kind: AmountKind.total);
    await show(tester, const Center(child: SizedBox(width: 280, child: row)));
    final amount = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: findWords('1,234,500원'),
        matching: find.byType(RichText),
      ),
    );
    expect(amount.size.height, lessThan(20 * 3.1 * 1.5));
  });

  testWidgets('안내 창의 제목은 본문보다 작아지지 않는다', (tester) async {
    await show(tester, view(const Sending(failures: 1)));
    final l10n = AppLocalizations.of(tester.element(find.byType(ReturnView)));
    expect(
      shownSize(tester, l10n.sendFailedTitle),
      greaterThan(shownSize(tester, l10n.sendFailedBody.split('\n').first)),
    );
  });

  testWidgets('글 옆의 아이콘은 글자와 함께 두 배까지 커진다', (tester) async {
    final notice = NoticeBanner(ParkingIssue.tactilePaving, onClose: () {});
    final icon = find.byIcon(Icons.warning_amber_rounded);
    for (final (scale, size) in [(1.0, 24.0), (1.5, 36.0), (3.1, 48.0)]) {
      await show(tester, notice, textScale: scale);
      expect(tester.getSize(icon).width, size, reason: '$scale');
    }
  });

  testWidgets('닫기와 뒤로 버튼의 그림도 커진다', (tester) async {
    await show(tester, view(const Returned(receipt)));
    expect(
      tester.getSize(find.byIcon(Icons.close)).width,
      greaterThanOrEqualTo(44),
    );
    await show(tester, view(const Shooting(20)));
    expect(
      tester.getSize(find.byIcon(Icons.arrow_back_ios_new)).width,
      greaterThanOrEqualTo(36),
    );
  });

  testWidgets('글자가 크면 누를 수 없는 라이더 추가는 숨기고 고장 신고는 키운다', (tester) async {
    await show(tester, view(const Riding()));
    expect(find.byIcon(Icons.person_add_alt_1), findsNothing);
    expect(shownSize(tester, '고장 신고'), 28);
    await show(tester, view(const Riding()), textScale: 1);
    expect(find.byIcon(Icons.person_add_alt_1), findsOneWidget);
  });

  testWidgets('큰 글자에서는 낱말 가운데에서 줄을 바꾸지 않는다', (tester) async {
    const text = '점자블록 밖으로 옮겨 주세요.';
    // 「주세요.」의 가운데에서 끊기는 너비.
    const words = Center(child: SizedBox(width: 300, child: WordText(text)));
    await show(tester, words);
    final shown = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(WordText),
        matching: find.byType(RichText),
      ),
    );
    final plain = shown.text.toPlainText(includeSemanticsLabels: false);
    for (final word in text.split(' ')) {
      final joined = word.split('').join('\u2060');
      final at = plain.indexOf(joined);
      expect(at, isNonNegative, reason: word);
      final boxes = shown.getBoxesForSelection(
        TextSelection(baseOffset: at, extentOffset: at + joined.length),
      );
      expect({for (final box in boxes) box.top}, hasLength(1), reason: word);
    }
  });

  testWidgets('화면 읽기에는 원래 글을 주고, 보통 글자에서는 글을 바꾸지 않는다', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, const WordText('옮겨 주세요.'));
    expect(find.bySemanticsLabel('옮겨 주세요.'), findsOneWidget);
    await show(tester, const WordText('옮겨 주세요.'), textScale: 1);
    expect(find.text('옮겨 주세요.'), findsOneWidget);
    semantics.dispose();
  });
}
