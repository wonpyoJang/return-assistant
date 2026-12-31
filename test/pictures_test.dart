@TestOn('vm')
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/return/ui/parts/pictures.dart';
import 'package:vector_graphics/vector_graphics.dart';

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
  final images = Directory('assets/return/images').listSync().whereType<File>();
  final icons = [
    for (final file in Directory('assets').listSync(recursive: true))
      if (file is File && file.path.endsWith('.svg')) file,
  ];

  test('파일은 디자인 시스템, 앱, 기능 가운데 한 주인의 폴더에 있다', () {
    final owners = {
      'app',
      'design',
      for (final feature in Directory('lib/features').listSync())
        _name(feature),
    };
    expect(owners, containsAll(Directory('assets').listSync().map(_name)));
  });

  test('배율마다 같은 그림이 정확한 크기로 있다', () async {
    expect(images, isNotEmpty);
    for (final scale in [2, 3]) {
      final names = Directory(
        'assets/return/images/$scale.0x',
      ).listSync().map(_name);
      expect(names, unorderedEquals(images.map(_name)));
      for (final image in images) {
        final one = await _decode(image.path);
        final big = await _decode(
          'assets/return/images/$scale.0x/${_name(image)}',
        );
        expect(
          (big.width, big.height),
          (one.width * scale, one.height * scale),
          reason: image.path,
        );
      }
    }
  });

  test('넣은 그림은 모두 쓰이고 명세에 적혀 있다', () {
    final code = [
      for (final path in [
        'lib/design/components/warning_sign.dart',
        'lib/features/return/ui/parts/pictures.dart',
      ])
        File(path).readAsStringSync(),
    ].join();
    final spec = File('docs/design/pictures.md').readAsStringSync();
    for (final file in [...images, ...icons]) {
      expect(code, contains(_name(file)));
      expect(spec, contains(file.path));
    }
  });

  test('SVG는 모두 빌드할 때 바뀌어 앱이 그릴 수 있다', () async {
    expect(icons, isNotEmpty);
    for (final icon in icons) {
      final picture = await vg.loadPicture(AssetBytesLoader(icon.path), null);
      expect(picture.size.isEmpty, isFalse, reason: icon.path);
    }
  });

  testWidgets('그림을 못 읽어도 자리만 비고 화면은 그대로다', (tester) async {
    await tester.pumpWidget(
      app(
        DefaultAssetBundle(
          bundle: _NoPictures(),
          child: const Column(
            children: [
              IconTheme(data: IconThemeData(size: 52), child: WarningSign()),
              IssuePicture(IssueScene.road),
              PiggyBank(),
              ReviewBike(),
              Text('글'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(WarningSign)), const Size.square(52));
    expect(tester.getSize(find.byType(IssuePicture)), const Size(176, 121));
    expect(tester.getSize(find.byType(PiggyBank)), const Size.square(38));
    expect(tester.getSize(find.byType(ReviewBike)), const Size(116, 88));
    expect(find.text('글'), findsOneWidget);
  });
}
