@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';

/// 한 곳에서만 쓰는 그림이라 색을 직접 적는다.
const _pictures = {
  'lib/app/fake_fault_camera.dart',
  'lib/app/street_scene.dart',
  'lib/features/return/ui/riding/map_sketch.dart',
};

/// 명세의 표에서 토큰의 이름과 값만 읽는다. 컴포넌트의 이름은 대문자로 시작한다.
Map<String, List<String>> _written() {
  final row = RegExp(r'^\| `([a-z]\w*)` \| (.+) \| [^|]+ \|$', multiLine: true);
  final spec = File('docs/design/system.md').readAsStringSync();
  return {
    for (final match in row.allMatches(spec))
      match[1]!: match[2]!.split(' | ').map(_plain).toList(),
  };
}

/// `0xFFFFC107`과 `FFC107`, `8.0`과 `8`을 같은 값으로 본다.
String _plain(String value) => value
    .replaceFirst(RegExp(r'^0x(FF(?=\w{6}$))?'), '')
    .replaceFirst(RegExp(r'\.0$'), '');

Map<String, List<String>> _coded() {
  String read(String name) =>
      File('lib/design/tokens/$name.dart').readAsStringSync();
  final constant = RegExp(r'static const (\w+) = ([^;]+);');
  final hex = RegExp(r'0x\w{8}');
  final style = RegExp(r'static final (\w+) = _style\((\S+), ([\d.]+)(.*)\);');
  return {
    for (final match in constant.allMatches(read('colors')))
      match[1]!: [for (final m in hex.allMatches(match[2]!)) _plain(m[0]!)],
    for (final match in style.allMatches(read('type')))
      match[1]!: [match[2]!, match[3]!, match[4]!.isEmpty ? '400' : '600'],
    for (final match in constant.allMatches(read('shape')))
      match[1]!: [_plain(match[2]!)],
  };
}

/// `lib/design/tokens/` 밖에서 [pattern]이 나오는 파일.
Set<String> _filesWith(RegExp pattern) => {
  for (final file in Directory('lib').listSync(recursive: true))
    if (file is File && file.path.endsWith('.dart'))
      if (!file.path.startsWith('lib/design/tokens/'))
        if (pattern.hasMatch(file.readAsStringSync())) file.path,
};

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  test('토큰의 값이 명세와 같다', () => expect(_coded(), _written()));

  test('색은 토큰과 그림에서만 직접 적는다', () {
    expect(_filesWith(RegExp(r'\bColor\(0x')), _pictures);
  });

  test('상자의 모서리는 토큰으로 적는다', () {
    final number = RegExp(r'BorderRadius[\w.(: ]*\.circular\(\d');
    expect(_filesWith(number), {
      // 웹 데모가 그리는 휴대폰의 테두리다.
      'lib/app/demo_page.dart',
      // 배터리 그림의 테두리다.
      'lib/features/return/ui/riding/ride_card.dart',
    });
  });

  test('글자 크기는 토큰에서만 적는다', () {
    // 웹 데모의 조작판은 앱 화면이 아니다.
    final files = _filesWith(RegExp(r'fontSize: \d'));
    expect(files, {'lib/app/demo_page.dart'});
  });

  for (final brightness in Brightness.values) {
    test('${brightness.name}: 대비를 높이면 글자와 선이 더 뚜렷하다', () {
      Color on(Tone tone) => tone.on(brightness, strong: true);
      for (final (ink, ground, least) in [
        (DesignColors.onInk, DesignColors.ink, 7),
        (DesignColors.onSurface, DesignColors.surface, 7),
        (DesignColors.onSurface, DesignColors.surfaceLow, 7),
        (DesignColors.onSurfaceQuiet, DesignColors.surface, 7),
        (DesignColors.onSurfaceQuiet, DesignColors.surfaceLow, 7),
        (DesignColors.info, DesignColors.surface, 7),
        (DesignColors.info, DesignColors.surfaceLow, 7),
        (DesignColors.onInfoGround, DesignColors.infoGround, 7),
        (DesignColors.lost, DesignColors.surface, 7),
        (DesignColors.discount, DesignColors.surface, 7),
        (DesignColors.line, DesignColors.surface, 3),
        (DesignColors.infoSoft, DesignColors.surface, 3),
      ]) {
        expect(
          _contrast(on(ink), on(ground)),
          greaterThanOrEqualTo(least),
          reason: '${on(ink)} / ${on(ground)}',
        );
      }
    });

    test('${brightness.name}: 짝지은 색의 대비가 충분하다', () {
      Color on(Tone tone) => tone.on(brightness);
      for (final (ink, ground) in [
        (on(DesignColors.onInk), on(DesignColors.ink)),
        (on(DesignColors.onSurface), on(DesignColors.surface)),
        (on(DesignColors.onSurface), on(DesignColors.surfaceLow)),
        (on(DesignColors.onSurfaceQuiet), on(DesignColors.surface)),
        (on(DesignColors.onSurfaceQuiet), on(DesignColors.surfaceLow)),
        (on(DesignColors.info), on(DesignColors.surface)),
        (on(DesignColors.onInfoGround), on(DesignColors.infoGround)),
        (on(DesignColors.lost), on(DesignColors.surface)),
        (on(DesignColors.discount), on(DesignColors.surface)),
        (DesignColors.onWarning, DesignColors.warning),
        (DesignColors.onMember, DesignColors.member),
        (DesignColors.onMemberGround, DesignColors.memberGround),
        (DesignColors.onToast, DesignColors.toast),
        (DesignColors.onToast, DesignColors.control),
        (DesignColors.onCamera, DesignColors.camera),
        (DesignColors.onCamera, DesignColors.cameraTip),
      ]) {
        expect(
          _contrast(ink, ground),
          greaterThanOrEqualTo(4.5),
          reason: '$ink / $ground',
        );
      }
    });
  }
}
