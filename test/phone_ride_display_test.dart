import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:return_assistant/features/return/domain/value_object/ride_status.dart';
import 'package:return_assistant/features/return/infrastructure/device/phone_ride_display.dart';
import 'package:return_assistant/features/return/ui/labels.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('return_assistant/ride_display');
  setUpAll(initializeDateFormatting);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  final time = DateTime(2027, 1, 1, 14, 17);

  Future<List<Object?>> sent(String language, List<RideStatus> all) async {
    final calls = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'show');
      calls.add(call.arguments);
      return null;
    });
    final display = PhoneRideDisplay(
      lookupAppLocalizations(Locale(language)).rideStatus,
    );
    all.forEach(display.show);
    await pumpEventQueue();
    return calls;
  }

  test('상태마다 보일 글과 시작한 때를 넘긴다', () async {
    expect(
      await sent('ko', [
        OnRide(time),
        ReturnPending(pressedAt: time, isOffline: true),
        ReturnPending(pressedAt: time, isOffline: false),
        const RideEnded(minutes: 15),
      ]),
      [
        {
          'state': 'riding',
          'title': '이용 중',
          'body': '오후 2:17에 시작',
          'startedAtMs': time.millisecondsSinceEpoch,
        },
        {
          'state': 'pending',
          'title': '반납이 아직 끝나지 않았어요',
          'body': '신호가 잡히는 곳에서 앱을 열어 주세요.\n요금은 오후 2:17까지만 계산해요.',
          'brief': '미완료',
        },
        {
          'state': 'pending',
          'title': '반납이 아직 끝나지 않았어요',
          'body': '앱을 열어 확인해 주세요.\n요금은 오후 2:17까지만 계산해요.',
          'brief': '미완료',
        },
        {'state': 'ended', 'title': '반납했어요', 'body': '15분 이용 · 이제 가셔도 돼요'},
      ],
    );
  });

  test('영어 휴대폰에는 영어로 보인다', () async {
    final calls = await sent('en', [OnRide(time)]);
    expect((calls.single! as Map)['title'], 'Riding');
    expect((calls.single! as Map)['body'], startsWith('Started at 2:17'));
  });

  test('좁은 자리의 글은 7글자를 넘지 않는다', () {
    for (final locale in AppLocalizations.supportedLocales) {
      expect(
        lookupAppLocalizations(locale).rideStatusPendingBrief.length,
        lessThanOrEqualTo(7),
      );
    }
  });

  test('안드로이드에서만 알림을 허락할지 묻는다', () async {
    const notice = MethodChannel('return_assistant/late_notice');
    final asked = <String>[];
    messenger.setMockMethodCallHandler(notice, (call) async {
      asked.add('${debugDefaultTargetPlatformOverride!.name} ${call.method}');
      return true;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(notice, null);
    });
    final display = PhoneRideDisplay(
      lookupAppLocalizations(const Locale('ko')).rideStatus,
    );
    for (final phone in [TargetPlatform.iOS, TargetPlatform.android]) {
      debugDefaultTargetPlatformOverride = phone;
      await display.prepare();
    }
    expect(asked, ['android askPermission']);
  });

  test('보일 수 없는 휴대폰에서도 주행은 이어진다', () async {
    PhoneRideDisplay(
      lookupAppLocalizations(const Locale('ko')).rideStatus,
    ).show(OnRide(time));
    await pumpEventQueue();
    messenger.setMockMethodCallHandler(
      channel,
      (_) => throw PlatformException(code: 'broken'),
    );
    PhoneRideDisplay(
      lookupAppLocalizations(const Locale('ko')).rideStatus,
    ).show(OnRide(time));
    await pumpEventQueue();
  });
}
