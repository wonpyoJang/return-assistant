import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';

import 'screens.dart';

void main() {
  testWidgets('글이 짧아도 길어도 같은 자리에서 시작한다', (tester) async {
    tester.view
      ..physicalSize = const Size(393, 852)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final words in ['끝', '아주 길어서 한 줄에 다 들어가지 않는 글' * 5]) {
      await tester.pumpWidget(
        app(
          OutcomeLayout(
            picture: const Icon(Icons.check),
            title: words,
            body: '설명',
          ),
        ),
      );
      expect(tester.getTopLeft(find.text(words)).dx, 20);
    }
  });
}
