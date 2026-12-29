import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/landing.dart';
import 'package:return_assistant/features/place_search/application/place_search_parts.dart';
import 'package:return_assistant/features/place_search/application/state/chosen_place_notifier.dart';
import 'package:return_assistant/features/place_search/domain/entity/return_place.dart';
import 'package:return_assistant/features/place_search/domain/interface/repository/recent_words_repository.dart';
import 'package:return_assistant/features/place_search/domain/value_object/recent_words.dart';
import 'package:return_assistant/features/place_search/infrastructure/fake/fake_place_server.dart';
import 'package:return_assistant/features/place_search/infrastructure/fake/fake_places.dart';
import 'package:return_assistant/features/place_search/ui/place_bar.dart';
import 'package:return_assistant/features/place_search/ui/place_search_view.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import 'demo.dart';
import 'screens.dart';

class _Memory implements RecentWordsRepository {
  @override
  Future<RecentWords> load() async => const RecentWords(['은행나무', '강변']);

  @override
  Future<void> save(RecentWords words) async {}
}

class _Chosen extends ChosenPlaceNotifier {
  @override
  ReturnPlace? build() => fakePlaces.first;
}

Widget _with(Widget child, {bool offline = false, bool chosen = false}) =>
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        placeServerProvider.overrideWithValue(
          FakePlaceServer(isOffline: () => offline),
        ),
        recentWordsRepositoryProvider.overrideWithValue(_Memory()),
        if (chosen) chosenPlaceProvider.overrideWith(_Chosen.new),
      ],
      child: child,
    );

void main() {
  const answered = Duration(seconds: 2);

  /// 다섯 상태를 차례로 보인다.
  Future<void> everyScreen(
    WidgetTester tester,
    Widget Function(Widget screen) wrap,
    Future<void> Function(String name) check,
  ) async {
    for (final chosen in [false, true]) {
      final bar = Column(children: [PlaceBar(onSearch: () {})]);
      await tester.pumpWidget(wrap(_with(bar, chosen: chosen)));
      await check('줄 $chosen');
    }
    for (final (word, offline) in [
      ('', false),
      ('', true),
      ('은행나무', false),
      ('달맞이고개', false),
      ('강변', true),
    ]) {
      await tester.pumpWidget(
        wrap(_with(PlaceSearchView(onClose: () {}), offline: offline)),
      );
      await tester.pump();
      if (word.isNotEmpty) {
        await tester.enterText(find.byType(TextField), word);
        await tester.pump();
      }
      await check('찾는 중 $word');
      await tester.pump(answered);
      await tester.pump(answered);
      await check('$word 끊김 $offline');
    }
    await tester.pumpWidget(const SizedBox());
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 글자를 가장 크게 해도 넘치지 않는다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await everyScreen(
        tester,
        (screen) => app(screen, locale: locale, textScale: 3.1),
        (name) async => expect(tester.takeException(), isNull, reason: name),
      );
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name}: 누를 곳이 크고 이름이 있고 글자가 또렷하다', (tester) async {
      final semantics = tester.ensureSemantics();
      await everyScreen(
        tester,
        (screen) => app(screen, brightness: brightness),
        (name) async {
          for (final rule in [
            iOSTapTargetGuideline,
            androidTapTargetGuideline,
            labeledTapTargetGuideline,
            // Flutter 3.44의 대비 검사는 웹에서 이미 버린 그림을 읽어 실패한다.
            if (!kIsWeb) textContrastGuideline,
          ]) {
            await expectLater(tester, meetsGuideline(rule), reason: name);
          }
        },
      );
      semantics.dispose();
    });
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('${platform.name}의 방식으로 닫는다', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      var closed = 0;
      await tester.pumpWidget(
        app(
          _with(PlaceSearchView(onClose: () => closed++)),
          locale: const Locale('ko'),
        ),
      );
      final apple = platform == TargetPlatform.iOS;
      expect(find.text('취소'), apple ? findsOneWidget : findsNothing);
      await tester.tap(apple ? find.text('취소') : find.byType(BackButton));
      expect(closed, 1);
      await tester.pump(answered);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('처음에는 키보드를 올리지 않는다', (tester) async {
    await tester.pumpWidget(app(_with(PlaceSearchView(onClose: () {}))));
    await tester.pump(answered);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  group('데모에서', () {
    late Demo demo;

    Future<void> search(WidgetTester tester, String word) async {
      await tester.enterText(find.byType(TextField), word);
      await demo.settle(tester);
    }

    testWidgets('찾아서 고르면 주행 화면에 남고, 다시 열면 찾은 말이 있다', (tester) async {
      demo = Demo();
      await demo.open(tester);
      await demo.tap(tester, '반납할 곳 찾기');
      expect(find.text('은행나무 공원 남문'), findsOneWidget);
      expect(find.text('강변 산책로 입구'), findsNothing);
      await search(tester, '강변');
      await demo.tap(tester, '강변 산책로 입구');
      expect(demo.place, AppPaths.ride);
      await demo.tap(tester, '강변 산책로 입구 900m');
      await demo.tap(tester, '강변');
      expect(find.text('다리 아래 거치대'), findsOneWidget);
      await tester.tap(find.byTooltip('적은 말 지우기'));
      await demo.settle(tester);
      await demo.tap(tester, '모두 지우기');
      expect(find.text('강변'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('고른 곳은 지울 수 있고, 새로 타면 비워진다', (tester) async {
      demo = Demo();
      await demo.open(tester);
      for (final clear in [
        () => tester.tap(find.byTooltip('고른 곳 지우기')),
        () => demo.tap(tester, '새로 타기'),
      ]) {
        await demo.tap(tester, '반납할 곳 찾기');
        await demo.tap(tester, '별빛도서관 정문 옆');
        expect(find.text('반납할 곳 찾기'), findsNothing);
        await clear();
        await demo.settle(tester);
        expect(find.text('반납할 곳 찾기'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('통신이 돌아오면 적은 말을 저절로 다시 찾는다', (tester) async {
      demo = Demo()..server.network = Network.offline;
      await demo.open(tester);
      await demo.tap(tester, '반납할 곳 찾기');
      await search(tester, '강변');
      expect(find.text('다시 찾기'), findsOneWidget);
      demo.server.network = Network.normal;
      await demo.settle(tester);
      await demo.settle(tester);
      expect(find.text('강변 산책로 입구'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('통신이 끊겨 못 찾아도 닫고 반납할 수 있다', (tester) async {
      demo = Demo()..server.network = Network.offline;
      await demo.open(tester);
      await demo.tap(tester, '반납할 곳 찾기');
      await search(tester, '강변');
      expect(find.textContaining('반납은 할 수 있어요'), findsOneWidget);
      demo.server.network = Network.normal;
      await demo.tap(tester, '다시 찾기');
      expect(find.text('강변 산책로 입구'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await demo.settle(tester);
      expect(find.text('주행 종료하기').hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('연달아 눌러도 하나만 뜨고, 쓰던 찾기를 링크가 닫지 않는다', (tester) async {
      demo = Demo();
      await demo.open(tester);
      final at = tester.getCenter(find.text('반납할 곳 찾기'));
      await tester.tapAt(at);
      await tester.tapAt(at);
      await demo.settle(tester);
      await demo.link(tester, AppPaths.ride);
      expect(find.byType(PlaceSearchView, skipOffstage: false), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
