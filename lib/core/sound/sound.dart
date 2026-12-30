import 'package:riverpod/riverpod.dart';

/// 짧은 효과음. 소리가 나지 않아도 하던 일은 그대로 이어진다.
abstract interface class Sound {
  void praise();
}

/// 웹 데모처럼 소리를 내지 않는 곳에서 쓴다.
class _Silent implements Sound {
  const _Silent();

  @override
  void praise() {}
}

final soundProvider = Provider<Sound>((_) => const _Silent());
