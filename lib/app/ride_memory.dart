import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/prefs_client.dart';
import '../core/result.dart';
import '../features/return/application/state/return_state.dart';
import '../features/return/domain/value_object/decision.dart';
import '../features/return/domain/value_object/fare_rule.dart';
import '../features/return/domain/value_object/receipt.dart';

/// 진입점이 화면을 띄우기 전에 [RideMemory.load]를 마친 것으로 바꾼다.
final rideMemoryProvider = Provider(
  (ref) => RideMemory(ref.watch(prefsClientProvider)),
);

/// 앱을 껐다 켜도 이어질 주행. 대여가 가짜라 타고 있는지 물어볼 서버가 없어
/// 휴대폰에 남긴다.
class RideMemory {
  RideMemory(this._prefs);

  static const _key = 'ride';

  /// 요금을 세는 가장 긴 시간. 더 오래된 주행은 잊고 새로 시작한다.
  static const limit = Duration(minutes: FareRule.maxMinutes);

  final PrefsClient _prefs;

  DateTime? _startedAt;
  Returned? _returned;

  /// 남긴 주행이 없으면 null이다.
  DateTime? get startedAt => _startedAt;

  /// 이 주행의 반납이 끝났으면 그 결과.
  Returned? get returned => _returned;

  /// 읽지 못한 기록은 이어 갈 수 없으므로 없는 것으로 본다.
  Future<void> load() async {
    final json = switch (await _prefs.read(_key)) {
      Ok(:final value) => value,
      Failed() => null,
    };
    if (json case {'started_at_ms': final int startedAtMs}) {
      final startedAt = DateTime.fromMillisecondsSinceEpoch(
        startedAtMs,
        isUtc: true,
      );
      final ridden = clock.now().difference(startedAt);
      if (ridden.isNegative || ridden > limit) return;
      _startedAt = startedAt;
      _returned = _readReturned(json['returned']);
    }
  }

  void start(DateTime startedAt) {
    _startedAt = startedAt;
    _returned = null;
    _save();
  }

  void finish(Returned returned) {
    _returned = returned;
    _save();
  }

  void _save() => unawaited(
    _prefs.write(_key, {
      'started_at_ms': _startedAt?.millisecondsSinceEpoch,
      'returned': switch (_returned) {
        null => null,
        Returned(:final receipt, :final review) => {
          'minutes': receipt.minutes,
          'fare': receipt.fare,
          'discount': receipt.discount,
          'review': review?.name,
        },
      },
    }),
  );

  /// 늦은 답을 기다리던 것은 앱이 꺼지며 끊겨 잇지 않는다.
  static Returned? _readReturned(Object? json) => switch (json) {
    {
      'minutes': final int minutes,
      'fare': final int fare,
      'discount': final int discount,
      'review': final String? review,
    } =>
      Returned(
        Receipt(minutes: minutes, fare: fare, discount: discount),
        // 모르는 까닭을 비워 두면 잘 세웠다고 칭찬하게 된다.
        review: review == null
            ? null
            : ReviewReason.values.asNameMap()[review] ?? ReviewReason.noAnswer,
      ),
    _ => null,
  };
}
