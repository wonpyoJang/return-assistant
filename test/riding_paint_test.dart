import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/riding/map_sketch.dart';
import 'package:return_assistant/features/return/ui/riding/riding_view.dart';

import 'screens.dart';

/// 그린 도형과 그 가운데 화면 밖에 놓인 것을 센다.
class _Counter implements Canvas {
  _Counter(this._screen);
  final Rect _screen;
  final _at = Matrix4.identity();
  int drawn = 0;
  int outside = 0;

  void _count(Rect shape) {
    drawn++;
    if (!MatrixUtils.transformRect(_at, shape).overlaps(_screen)) outside++;
  }

  @override
  void translate(double dx, double dy) => _at.translateByDouble(dx, dy, 0, 1);

  @override
  void rotate(double radians) => _at.rotateZ(radians);

  @override
  void drawRect(Rect rect, Paint paint) => _count(rect);

  @override
  void drawCircle(Offset center, double radius, Paint paint) =>
      _count(Rect.fromCircle(center: center, radius: radius));

  @override
  void drawPath(Path path, Paint paint) => _count(path.getBounds());

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final _map = find.descendant(
  of: find.byType(MapSketch),
  matching: find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter != null,
  ),
);

void main() {
  /// [seconds]초 뒤의 한 장면에서 다시 그린 것.
  Future<List<RenderObject>> repainted(WidgetTester tester, int seconds) async {
    final objects = <RenderObject>[];
    debugOnProfilePaint = objects.add;
    await tester.pump(Duration(seconds: seconds));
    debugOnProfilePaint = null;
    return objects;
  }

  Future<void> ride(WidgetTester tester, {required int riddenSeconds}) async {
    final server = FakeServer(
      rideStartedAt: clock.now().subtract(Duration(seconds: riddenSeconds)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [connectionProvider.overrideWithValue(server)],
        child: app(
          RidingView(
            startedAt: server.rideStartedAt,
            fareRule: FakeServer.fareRule,
            stopped: null,
            onReturn: () {},
            onReportFault: () {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('요금이 그대로면 1초가 지나도 아무것도 다시 그리지 않는다', (tester) async {
    await ride(tester, riddenSeconds: 12 * 60 + 10);
    expect(await repainted(tester, 1), isEmpty);
  });

  testWidgets('요금이 바뀌면 글자만 다시 그리고 지도는 그대로 둔다', (tester) async {
    await ride(tester, riddenSeconds: 12 * 60);
    expect(find.textContaining('12'), findsWidgets);

    final map = tester.renderObject(_map);
    final objects = await repainted(tester, 1);

    expect(objects.whereType<RenderParagraph>(), isNotEmpty);
    expect(objects, isNot(contains(map)));
    expect(find.textContaining('13'), findsWidgets);
  });

  for (final size in const [Size(320, 568), Size(393, 852), Size(1024, 768)]) {
    testWidgets('지도는 화면에 보이는 것만 그린다 $size', (tester) async {
      await tester.pumpWidget(app(const MapSketch()));
      final paint = tester.widget<CustomPaint>(_map);
      final counter = _Counter(Offset.zero & size);
      paint.painter!.paint(counter, size);
      expect(counter.drawn, greaterThan(100));
      expect(counter.outside, lessThan(counter.drawn * 0.2));
    });
  }
}
