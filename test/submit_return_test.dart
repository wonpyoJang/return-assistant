import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/application/use_case/submit_return.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/interface/port/return_server.dart';
import 'package:return_assistant/features/return/domain/interface/repository/draft_repository.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';

final _draft = ReturnDraft(
  returnId: 'first',
  pressedAt: DateTime.utc(2026, 12, 30),
).sending(photoId: 'photo');

const _receipt = Receipt(minutes: 13, fare: 1750);

/// 부른 차례를 [log]에 남긴다. 답과 저장은 시험이 정할 때 끝난다.
class _World implements ReturnServer, DraftRepository {
  final log = <String>[];
  final saved = Completer<void>();
  final answer = Completer<ReturnResult>();
  final cleared = Completer<void>();

  @override
  Future<ReturnDraft?> load() async => null;

  @override
  Future<void> save(ReturnDraft draft) {
    log.add('save');
    return saved.future;
  }

  @override
  Future<ReturnResult> finish(ReturnDraft draft) {
    log.add('send');
    return answer.future;
  }

  @override
  Future<void> clear() {
    log.add('clear');
    return cleared.future;
  }
}

void main() {
  late _World world;
  late SubmitReturn submit;

  setUp(() {
    world = _World();
    submit = SubmitReturn(server: world, drafts: world);
  });

  test('휴대폰에 남긴 뒤에 보내고 서버가 받으면 지운다', () async {
    final result = submit(_draft);
    await pumpEventQueue();
    expect(world.log, ['save'], reason: '남기기 전에는 보내지 않는다');
    world.saved.complete();
    await pumpEventQueue();
    expect(world.log, ['save', 'send'], reason: '받기 전에는 지우지 않는다');
    world.answer.complete(const Ok(_receipt));
    expect(await result, isA<Ok<Receipt, Failure>>());
    expect(world.log, ['save', 'send', 'clear']);
  });

  test('실패하면 다시 보낼 수 있게 남겨 둔다', () async {
    world.saved.complete();
    world.answer.complete(const Failed(Failure.disconnected));
    expect(await submit(_draft), isA<Failed<Receipt, Failure>>());
    expect(world.log, ['save', 'send']);
  });

  test('남기는 사이 새로 타면 보내지 않는다', () async {
    final result = submit(_draft);
    submit.stop();
    world.saved.complete();
    expect(await result, isNull);
    expect(world.log, ['save']);
  });

  test('보내는 사이 새로 타면 새 주행의 기록을 지우지 않는다', () async {
    world.saved.complete();
    final result = submit(_draft);
    await pumpEventQueue();
    submit.stop();
    world.answer.complete(const Ok(_receipt));
    expect(await result, isNull);
    expect(world.log, ['save', 'send']);
  });

  test('답이 끝내 오지 않으면 실패로 끝내 다시 보낼 수 있게 한다', () {
    fakeAsync((time) {
      // 답을 가짜 시간 안에서 만들어야 그 시간에 맞춰 도착한다.
      world = _World();
      submit = SubmitReturn(server: world, drafts: world);
      ReturnResult? result;
      unawaited(submit(_draft).then((value) => result = value));
      world.saved.complete();
      time.flushMicrotasks();
      time.elapse(SubmitReturn.sendLimit - const Duration(milliseconds: 1));
      expect(result, isNull);
      time.elapse(const Duration(milliseconds: 1));
      expect((result! as Failed).failure, Failure.timedOut);
      world.answer.complete(const Ok(_receipt));
      time.flushMicrotasks();
      expect(world.log, ['save', 'send'], reason: '늦은 답은 기록을 지우지 않는다');
    });
  });
}
