import 'package:flutter/widgets.dart';

/// 펼친 휴대폰이나 태블릿처럼 넓은 창. 기기 이름이나 방향으로 나누지 않는다.
bool isWideWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 600;

/// 접은 휴대폰의 바깥 화면처럼 낮은 창. 그림을 빼고 글과 버튼을 먼저 보인다.
bool isShortWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 480;
