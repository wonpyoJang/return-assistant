import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/domain/entity/parking_record.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';
import 'package:return_assistant/features/parking_log/ui/labels.dart';
import 'package:return_assistant/features/parking_log/ui/parking_record_view.dart';

import 'screens.dart';

/// 한 점짜리 PNG.
final _dot = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

class _WithPhoto extends MemoryParkingLog {
  _WithPhoto(this._photo)
    : super([
        ParkingRecord(
          returnId: 'a',
          parkedAt: DateTime.utc(2026, 12, 30),
          minutes: 13,
          fare: 1750,
          broken: const {},
        ),
      ]);
  final Uint8List? _photo;

  @override
  Future<List<int>?> photo(String returnId) async => _photo;
}

void main() {
  Future<void> show(
    WidgetTester tester,
    Uint8List? photo, {
    Locale locale = const Locale('ko'),
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          parkingLogRepositoryProvider.overrideWithValue(_WithPhoto(photo)),
        ],
        child: app(
          ParkingRecordView('a', onClose: () {}),
          locale: locale,
          textScale: textScale,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('사진을 눌러 전체를 크게 보고 닫는다', (tester) async {
    final semantics = tester.ensureSemantics();
    tester.view
      ..physicalSize = const Size(393, 852)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, _dot);
    expect(find.text('볼 수 있는 사진이 없어요.'), findsNothing);
    expect(find.textContaining('휴대폰에도 남겼어요'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('반납할 때 낸 사진 크게 보기'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('반납할 때 낸 사진'), findsOneWidget);
    final whole = tester.widget<Image>(find.byType(Image).last);
    expect(whole.fit, BoxFit.contain);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.text('100점'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('남긴 사진이 없으면 없다고 말하고 점수는 그대로 보인다', (tester) async {
    await show(tester, null);
    expect(find.text('볼 수 있는 사진이 없어요.'), findsOneWidget);
    expect(find.textContaining('휴대폰에도 남겼어요'), findsNothing);
    expect(find.text('100점'), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: 작은 화면에서 글자를 가장 크게 해도 넘치지 않는다', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await show(tester, _dot, locale: locale, textScale: 3.1);
      expect(tester.takeException(), isNull);
    });
  }
}
