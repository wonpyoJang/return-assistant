@TestOn('vm')
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/pictures.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/ui/returned/judge_card.dart';

import 'screens.dart';

class _NoPictures extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      Future.error(FlutterError('$key 파일이 없다'));
}

Future<ui.Image> _decode(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

String _name(FileSystemEntity file) => file.path.split('/').last;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final images = Directory('assets/images').listSync().whereType<File>();
  final icons = Directory('assets/icons').listSync().whereType<File>();

  test('배율마다 같은 그림이 정확한 크기로 있다', () async {
    expect(images, isNotEmpty);
    for (final scale in [2, 3]) {
      final names = Directory('assets/images/$scale.0x').listSync().map(_name);
      expect(names, unorderedEquals(images.map(_name)));
      for (final image in images) {
        final one = await _decode(image.path);
        final big = await _decode('assets/images/$scale.0x/${_name(image)}');
        expect(
          (big.width, big.height),
          (one.width * scale, one.height * scale),
          reason: image.path,
        );
      }
    }
  });

  test('넣은 그림은 모두 쓰이고 명세에 적혀 있다', () {
    final code = File('lib/core/pictures.dart').readAsStringSync();
    final spec = File('docs/design/pictures.md').readAsStringSync();
    for (final file in [...images, ...icons]) {
      expect(code, contains(_name(file)));
      expect(spec, contains(file.path));
    }
  });

  Future<ReturnedBike> bikeOn(
    WidgetTester tester, {
    ReviewReason? review,
    double width = 362,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      app(
        Center(
          child: SizedBox(width: width, child: JudgeCard(review)),
        ),
        textScale: textScale,
      ),
    );
    return tester.widget(find.byType(ReturnedBike));
  }

  testWidgets('자전거는 판정에 맞는 그림으로 보인다', (tester) async {
    expect((await bikeOn(tester)).needsReview, isFalse);
    final asked = await bikeOn(tester, review: ReviewReason.unsure);
    expect(asked.needsReview, isTrue);
    expect(asked.faint, isFalse);
  });

  testWidgets('글자와 겹칠 수 있으면 자전거가 흐려진다', (tester) async {
    expect((await bikeOn(tester, width: 339)).faint, isTrue);
    expect((await bikeOn(tester, width: 340)).faint, isFalse);
    expect((await bikeOn(tester, textScale: 1.4)).faint, isTrue);
    expect((await bikeOn(tester, textScale: 1.3)).faint, isFalse);
  });

  testWidgets('그림을 못 읽어도 자리만 비고 화면은 그대로다', (tester) async {
    await tester.pumpWidget(
      app(
        DefaultAssetBundle(
          bundle: _NoPictures(),
          child: const Column(
            children: [
              IconTheme(data: IconThemeData(size: 52), child: WarningSign()),
              PiggyBank(),
              ReturnedBike(needsReview: true),
              Text('글'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(WarningSign)), const Size.square(52));
    expect(tester.getSize(find.byType(PiggyBank)), const Size.square(38));
    expect(tester.getSize(find.byType(ReturnedBike)), const Size(116, 88));
    expect(find.text('글'), findsOneWidget);
  });
}
