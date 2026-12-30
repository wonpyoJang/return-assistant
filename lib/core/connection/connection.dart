import 'dart:async';

import 'package:riverpod/riverpod.dart';

import '../result.dart';

/// 지금 통신이 되는지를 바뀔 때마다 알려 준다.
///
/// 미리 알리고 다시 묻기를 앞당기는 데만 쓴다. 틀릴 수 있으므로 이 값을 보고
/// 요청을 막지 않는다. 되는지는 보내 봐야 안다.
abstract interface class Connection {
  Stream<bool> get online;
}

/// 휴대폰에게 묻지 못하는 곳에서는 늘 되는 것으로 본다.
class _AlwaysOnline implements Connection {
  const _AlwaysOnline();

  @override
  Stream<bool> get online => const Stream.empty();
}

final connectionProvider = Provider<Connection>((_) => const _AlwaysOnline());

/// 끊겼다고 들은 뒤에만 false다.
final isOnlineProvider = NotifierProvider<_IsOnline, bool>(_IsOnline.new);

class _IsOnline extends Notifier<bool> {
  @override
  bool build() {
    final hearing = ref
        .watch(connectionProvider)
        .online
        .listen((now) => state = now);
    ref.onDispose(() => unawaited(hearing.cancel()));
    return true;
  }
}

extension BackOnline on Ref {
  /// 끊겼던 통신이 돌아올 때마다 [act]를 부른다.
  void onBackOnline(void Function() act) => listen(isOnlineProvider, (_, now) {
    if (now) act();
  });

  /// 답을 받지 못했으면 통신이 돌아왔을 때 처음부터 다시 묻는다.
  Future<Result<T, F>> askUntilAnswered<T, F>(
    Future<Result<T, F>> Function() ask,
  ) async {
    var failed = false;
    onBackOnline(() {
      if (failed) invalidateSelf();
    });
    final result = await ask();
    failed = result is Failed;
    return result;
  }
}
