import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/fault_report/application/fault_report_cubit.dart';
import 'package:return_assistant/features/fault_report/application/fault_report_state.dart';
import 'package:return_assistant/features/fault_report/domain/entity/fault_report.dart';
import 'package:return_assistant/features/fault_report/domain/interface/port/fault_server.dart';
import 'package:return_assistant/features/fault_report/domain/value_object/fault_part.dart';

/// 답을 줄 때까지 붙들어 둔다.
class _Server implements FaultServer {
  final sent = <FaultReport>[];
  var _reply = Completer<Failure?>();

  @override
  Future<Failure?> send(FaultReport report) {
    sent.add(report);
    return (_reply = Completer()).future;
  }

  Future<void> answer(Failure? failure) async {
    _reply.complete(failure);
    await pumpEventQueue();
  }
}

void main() {
  late _Server server;
  late FaultReportCubit cubit;
  const chain = FaultReport('f', parts: {FaultPart.pedalOrChain});

  setUp(() {
    server = _Server();
    cubit = FaultReportCubit(server: server, newId: () => 'f');
  });
  tearDown(() => cubit.close());

  test('여러 곳을 고르고, 다시 누르면 뺀다', () {
    cubit
      ..toggle(FaultPart.brake)
      ..toggle(FaultPart.pedalOrChain)
      ..toggle(FaultPart.brake);
    expect(cubit.state, const WritingReport(chain));
  });

  test('사진을 붙인 뒤 고른 곳을 바꾸거나 다시 찍어도 나머지는 그대로다', () async {
    cubit
      ..attach('a.jpg')
      ..toggle(FaultPart.pedalOrChain);
    expect(cubit.state.report.photo, 'a.jpg');
    cubit.attach('b.jpg');
    const both = FaultReport(
      'f',
      parts: {FaultPart.pedalOrChain},
      photo: 'b.jpg',
    );
    expect(cubit.state, const WritingReport(both));
    unawaited(cubit.send());
    cubit.attach('c.jpg');
    await server.answer(Failure.unreachable);
    expect(cubit.state, const ReportNotSent(both));
  });

  test('아무 곳도 고르지 않으면 보내지 않는다', () async {
    await cubit.send();
    expect(cubit.state, const WritingReport(FaultReport('f')));
    expect(server.sent, isEmpty);
  });

  test('보내는 동안 다시 누르거나 고쳐도 한 번만 보낸다', () async {
    cubit.toggle(FaultPart.pedalOrChain);
    unawaited(cubit.send());
    unawaited(cubit.send());
    cubit.toggle(FaultPart.brake);
    expect(cubit.state, const SendingReport(chain));
    await server.answer(null);
    expect(cubit.state, const ReportSent(chain));
    await cubit.send();
    expect(server.sent, [chain]);
  });

  for (final why in Failure.values) {
    test('${why.name}: 실패하면 고른 내용을 두고 같은 번호로 다시 보낸다', () async {
      cubit.toggle(FaultPart.pedalOrChain);
      unawaited(cubit.send());
      await server.answer(why);
      expect(cubit.state, const ReportNotSent(chain));
      unawaited(cubit.send());
      await server.answer(null);
      expect(cubit.state, const ReportSent(chain));
      expect(server.sent, [chain, chain]);
    });
  }

  test('화면을 닫은 뒤에 온 답은 오류를 내지 않는다', () async {
    cubit.toggle(FaultPart.pedalOrChain);
    unawaited(cubit.send());
    await cubit.close();
    await server.answer(null);
    expect(cubit.state, const SendingReport(chain));
  });

  test('번호를 정하지 않으면 신고마다 다르게 만든다', () async {
    final others = [
      for (var i = 0; i < 2; i++) FaultReportCubit(server: server),
    ];
    expect(others.map((c) => c.state.report.id).toSet(), hasLength(2));
    for (final other in others) {
      await other.close();
    }
  });

  group('주행을 끝내라고 권하는 고장', () {
    const unsafe = {
      FaultPart.brake,
      FaultPart.wheel,
      FaultPart.handlebarOrSeat,
    };
    for (final part in FaultPart.values) {
      test(part.name, () {
        final report = const FaultReport('f').toggle(part);
        expect(report.shouldStopRiding, unsafe.contains(part));
      });
    }

    test('여러 곳 가운데 하나만 위험해도 권한다', () {
      expect(chain.toggle(FaultPart.brake).shouldStopRiding, isTrue);
    });
  });
}
