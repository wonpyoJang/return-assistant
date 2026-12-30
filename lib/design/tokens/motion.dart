/// 움직임의 길이. 언제 움직이는지는 docs/design/motion.md에 있다.
abstract final class Motion {
  static const slide = Duration(milliseconds: 300);
  static const fade = Duration(milliseconds: 300);
  static const praise = Duration(milliseconds: 1400);
  static const drop = Duration(milliseconds: 250);
}
