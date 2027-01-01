import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/fake_ride.dart';
import 'package:return_assistant/app/ride_memory.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
import 'package:return_assistant/features/return/application/state/return_notifier.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/interface/port/return_log.dart';
import 'package:return_assistant/features/return/domain/interface/repository/draft_repository.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/infrastructure/fake/no_notice.dart';
import 'package:riverpod/riverpod.dart';

import 'memory_prefs.dart';

final _now = DateTime.utc(2027, 1, 1, 5, 30);

class _Drafts implements DraftRepository {
  ReturnDraft? saved;

  @override
  Future<ReturnDraft?> load() async => saved;

  @override
  Future<void> save(ReturnDraft draft) async => saved = draft;

  @override
  Future<void> clear() async => saved = null;
}

class _Log extends Fake implements ReturnLog {}

void main() {
  late MemoryPrefs prefs;
  setUp(() => prefs = MemoryPrefs());

  Future<RideMemory> restart([Duration later = Duration.zero]) =>
      withClock(Clock.fixed(_now.add(later)), () async {
        final memory = RideMemory(PrefsClient(prefs: prefs));
        await memory.load();
        return memory;
      });

  test('앱을 껐다 켜도 같은 때부터 타고 있다', () async {
    (await restart()).start(_now);
    final memory = await restart(const Duration(minutes: 40));
    expect((memory.startedAt, memory.returned), (_now, null));
    final app = ProviderContainer.test(
      overrides: [
        rideMemoryProvider.overrideWithValue(memory),
        isOfflineProvider.overrideWithValue(() => false),
      ],
    );
    expect(app.read(fakeRideProvider).rideStartedAt, _now);
  });

  for (final review in [null, ...ReviewReason.values]) {
    test('끝낸 반납의 결과를 그대로 되살린다: ${review?.name}', () async {
      const receipt = Receipt(minutes: 13, fare: 1750, discount: 2700);
      (await restart())
        ..start(_now)
        ..finish(Returned(receipt, review: review, waiting: true));
      expect((await restart()).returned, Returned(receipt, review: review));
    });
  }

  test('새로 타면 앞 반납의 결과는 없어진다', () async {
    (await restart())
      ..start(_now)
      ..finish(const Returned(Receipt(minutes: 1, fare: 1)))
      ..start(_now);
    expect((await restart()).returned, isNull);
  });

  test('모르는 까닭으로 끝난 반납을 칭찬하지 않는다', () async {
    (await restart())
      ..start(_now)
      ..finish(
        const Returned(
          Receipt(minutes: 1, fare: 1),
          review: ReviewReason.noPhoto,
        ),
      );
    prefs.text = prefs.text!.replaceFirst('noPhoto', 'fromTheFuture');
    expect((await restart()).returned?.praised, isFalse);
  });

  test('하루가 지났거나 시계가 뒤로 갔으면 잊는다', () async {
    (await restart()).start(_now);
    expect((await restart(RideMemory.limit)).startedAt, _now);
    for (final later in [
      RideMemory.limit + const Duration(seconds: 1),
      const Duration(seconds: -1),
    ]) {
      expect((await restart(later)).startedAt, isNull);
    }
  });

  test('읽지 못하면 새로 시작한다', () async {
    for (final broken in ['[]', '{}', '{"started_at_ms":"어제"}', '{']) {
      prefs.text = broken;
      expect((await restart()).startedAt, isNull);
    }
    prefs.broken = true;
    expect((await restart()).startedAt, isNull);
  });

  test('끝낸 반납은 앱을 다시 켜도 또 보내지 않는다', () async {
    const ended = Returned(Receipt(minutes: 13, fare: 1750));
    final server = FakeServer();
    final drafts = _Drafts()
      ..saved = ReturnDraft(
        returnId: 'r',
        pressedAt: _now,
        step: DraftStep.sending,
      );
    Returned? last = ended;
    final app = ProviderContainer.test(
      overrides: [
        parkingJudgeProvider.overrideWithValue(FakeJudge()),
        returnServerProvider.overrideWithValue(server),
        draftRepositoryProvider.overrideWithValue(drafts),
        returnLogProvider.overrideWithValue(_Log()),
        deviceNoticeProvider.overrideWithValue(const NoNotice()),
        lastReturnProvider.overrideWithValue(() => last),
      ],
    );
    expect(app.read(returnProvider), ended);
    await pumpEventQueue();
    expect((server.requests, drafts.saved), (0, null));
    last = null;
    app.invalidate(returnProvider);
    expect(app.read(returnProvider), const Riding());
  });
}
