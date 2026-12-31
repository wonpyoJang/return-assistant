/// 여백과 컴포넌트 사이.
abstract final class Space {
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s20 = 20.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
}

/// 모서리는 크기가 아니라 컴포넌트로 고른다. 알약은 `StadiumBorder`로 그린다.
abstract final class Corner {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

/// 누르는 것의 높이와 아이콘의 크기.
abstract final class Extent {
  static const button = 60.0;
  static const touch = 48.0;
  static const shutter = 72.0;
  static const iconSm = 18.0;
  static const iconLg = 28.0;
}
