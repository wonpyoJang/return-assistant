import 'dart:math';

/// 같은 것을 여러 번 보내도 서버가 하나로 알아보게 하는 번호.
String randomId() {
  final random = Random.secure();
  return List.generate(16, (_) {
    return random.nextInt(256).toRadixString(16).padLeft(2, '0');
  }).join();
}
