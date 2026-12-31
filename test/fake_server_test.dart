import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/interface/port/return_server.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';
import 'package:return_assistant/features/return/infrastructure/dto/draft_dto.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';

/// 휴대폰의 시계처럼 마이크로초까지 있는 때다.
final _pressedAt = DateTime(2026, 12, 30, 9, 0, 0, 123, 456);

ReturnDraft _draft({
  String id = 'first',
  DateTime? pressedAt,
  String photoId = 'photo',
  ReviewReason? review,
}) => ReturnDraft(
  returnId: id,
  pressedAt: pressedAt ?? _pressedAt,
).sending(photoId: photoId, review: review);

void main() {
  late FakeServer server;

  setUp(() {
    server = FakeServer(
      rideStartedAt: _pressedAt.subtract(const Duration(minutes: 12)),
    );
  });

  /// [gap]씩 띄워 보내고 답을 보낸 차례대로 돌려준다.
  List<ReturnResult?> send(
    List<ReturnDraft> drafts, {
    Duration gap = const Duration(seconds: 1),
  }) {
    final answers = List<ReturnResult?>.filled(drafts.length, null);
    fakeAsync((time) {
      for (final (index, draft) in drafts.indexed) {
        server.finish(draft).then((answer) => answers[index] = answer);
        time.elapse(gap);
      }
      time.elapse(const Duration(seconds: 1));
    }, initialTime: _pressedAt.add(const Duration(minutes: 1)));
    return answers;
  }

  Receipt receipt(ReturnResult? result) =>
      (result! as Ok<Receipt, Failure>).value;
  Failure failure(ReturnResult? result) =>
      (result! as Failed<Receipt, Failure>).failure;

  test('같은 내용이 다시 오면 결제하지 않고 처음 영수증을 준다', () {
    final answers = send([_draft(), _draft()]);
    expect(receipt(answers.last), receipt(answers.first));
    expect(server.charges, 1);
  });

  for (final (name, other) in [
    (
      '누른 때',
      _draft(pressedAt: _pressedAt.subtract(const Duration(minutes: 5))),
    ),
    ('사진', _draft(photoId: 'other')),
  ]) {
    test('같은 번호인데 다른 $name: 거절하고 처음 결제를 그대로 둔다', () {
      final answers = send([_draft(), other, _draft()]);
      expect(failure(answers[1]), Failure.conflict);
      expect(receipt(answers[2]), receipt(answers[0]));
      expect(server.charges, 1);
    });
  }

  test('결제하는 사이 또 오면 처리 중이라고 답하고 한 번만 결제한다', () {
    final answers = send([
      _draft(),
      _draft(),
    ], gap: const Duration(milliseconds: 100));
    expect(answers.first, isA<Ok<Receipt, Failure>>());
    expect(failure(answers.last), Failure.inProgress);
    expect(server.charges, 1);
  });

  test('휴대폰에 남겼다가 다시 읽은 반납은 같은 내용이다', () {
    final saved = DraftDto.of(_draft()).toJson();
    final loaded = DraftDto.fromJson(saved).toDraft();
    expect(loaded, isNot(_draft()), reason: '마이크로초는 남지 않는다');
    final answers = send([_draft(), loaded]);
    expect(receipt(answers.last), receipt(answers.first));
  });

  test('확인할 까닭만 달라졌으면 거절하지 않는다', () {
    final answers = send([
      _draft(review: ReviewReason.skipped),
      _draft(review: ReviewReason.noAnswer),
    ]);
    expect(answers.last, isA<Ok<Receipt, Failure>>());
  });

  test('번호가 다르면 다른 반납이다', () {
    send([_draft(), _draft(id: 'second')]);
    expect(server.charges, 2);
  });
}
