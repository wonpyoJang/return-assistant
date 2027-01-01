import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_record.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';
import 'package:return_assistant/features/parking_log/ui/parking_history_view.dart';
import 'package:return_assistant/features/parking_log/ui/parts/record_row.dart';
import 'package:return_assistant/features/place_search/application/place_search_parts.dart';
import 'package:return_assistant/features/place_search/domain/interface/repository/recent_words_repository.dart';
import 'package:return_assistant/features/place_search/domain/value_object/recent_words.dart';
import 'package:return_assistant/features/place_search/infrastructure/fake/fake_place_server.dart';
import 'package:return_assistant/features/place_search/ui/parts/place_row.dart';
import 'package:return_assistant/features/place_search/ui/place_search_view.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/ui/riding/map_sketch.dart';

import 'screens.dart';

const _phone = Size(393, 852);
const _wide = [Size(750, 832), Size(904, 640), Size(834, 1194)];

Future<void> _open(WidgetTester tester, Size size, Widget screen) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app(screen, locale: const Locale('ko')));
  await settleScreen(tester);
}

/// 폭이 [width]이고 화면의 가운데에 있다.
void _expectCentered(WidgetTester tester, Finder found, double width) {
  final box = tester.getRect(found.first);
  final screen = tester.view.physicalSize.width;
  expect(box.width, width);
  expect(box.center.dx, screen / 2);
}

Widget _history() => ProviderScope(
  key: const ValueKey('history'),
  overrides: [
    parkingLogRepositoryProvider.overrideWithValue(
      MemoryParkingLog([
        ParkingRecord(
          returnId: 'r',
          parkedAt: DateTime(2026, 12, 30, 13),
          minutes: 13,
          fare: 1750,
          broken: const {},
        ),
      ]),
    ),
  ],
  child: ParkingHistoryView(onOpen: (_) {}, onClose: () {}),
);

Widget _places() => ProviderScope(
  key: const ValueKey('places'),
  overrides: [
    placeServerProvider.overrideWithValue(
      FakePlaceServer(isOffline: () => false),
    ),
    recentWordsRepositoryProvider.overrideWithValue(_NoWords()),
  ],
  child: PlaceSearchView(onClose: () {}),
);

class _NoWords implements RecentWordsRepository {
  @override
  Future<RecentWords> load() async => const RecentWords([]);

  @override
  Future<void> save(RecentWords words) async {}
}

void main() {
  for (final size in _wide) {
    testWidgets('$size에서 버튼은 480, 목록은 600까지만 늘어난다', (tester) async {
      await _open(tester, size, view(const Returned(discounted)));
      _expectCentered(tester, find.byType(MainButton), 480);

      await _open(tester, size, _history());
      _expectCentered(tester, find.byType(RecordRow), 600);

      await _open(tester, size, _places());
      await tester.pump(const Duration(seconds: 1));
      _expectCentered(tester, find.byType(PlaceRow), 600);
    });

    testWidgets('$size에서 팝업은 400까지만 늘어난다', (tester) async {
      await _open(tester, size, _popup());
      // 창의 양옆 여백 16을 뺀 너비다.
      _expectCentered(tester, find.byType(MainButton), 400 - 32);
    });
  }

  for (final (size, width) in const [
    (Size(904, 640), 361.6),
    (Size(640, 600), 360.0),
    (Size(750, 400), 360.0),
    (Size(700, 450), 360.0),
    (Size(1194, 834), 400.0),
  ]) {
    testWidgets('$size에서는 지도와 정보를 나란히 둔다', (tester) async {
      await _open(tester, size, view(const Riding()));
      final map = tester.getRect(find.byType(MapSketch));
      expect(map.width, closeTo(size.width - width, 0.1));
      expect(map.height, size.height);
      final button = tester.getRect(find.byType(MainButton));
      expect(button.left, greaterThan(map.right));
      expect(button.bottom, lessThanOrEqualTo(size.height));
      expect(find.text('고장 신고').hitTestable(), findsOne);
      final fare = tester.getRect(find.text('예상 요금'));
      expect(fare.left, greaterThan(map.right));
      expect(fare.bottom, lessThanOrEqualTo(button.top));
    });
  }

  for (final size in const [Size(750, 832), Size(640, 904)]) {
    testWidgets('$size에서는 지도가 화면 끝까지 깔린다', (tester) async {
      await _open(tester, size, view(const Riding()));
      expect(tester.getSize(find.byType(MapSketch)), size);
      _expectCentered(tester, find.byType(MainButton), 480);
    });
  }

  testWidgets('글자를 크게 키우면 넓어도 나란히 두지 않는다', (tester) async {
    tester.view
      ..physicalSize = const Size(904, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(view(const Riding()), textScale: 2));
    await settleScreen(tester);
    expect(tester.getSize(find.byType(MapSketch)).width, 904);
  });

  for (final size in const [
    Size(750, 832),
    Size(904, 640),
    Size(834, 1194),
    Size(700, 450),
  ]) {
    testWidgets('$size에서 글자를 크게 키워도 주행 화면이 잘리지 않는다', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(view(const Riding()), textScale: 2));
      await settleScreen(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('보통 휴대폰의 폭은 그대로다', (tester) async {
    await _open(tester, _phone, view(const Riding()));
    _expectCentered(tester, find.byType(MainButton), 393 - 40);

    await _open(tester, _phone, _history());
    _expectCentered(tester, find.byType(RecordRow), 393);

    await _open(tester, _phone, _popup());
    _expectCentered(tester, find.byType(MainButton), 393 - 48 - 32);
  });
}

Widget _popup() =>
    view(const NeedsMove(ParkingIssue.tactilePaving, canSkip: true));
