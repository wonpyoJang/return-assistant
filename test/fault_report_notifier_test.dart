import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/fault_report/application/fault_report_parts.dart';
import 'package:return_assistant/features/fault_report/application/state/fault_report_notifier.dart';
import 'package:return_assistant/features/fault_report/application/state/fault_report_state.dart';
import 'package:return_assistant/features/fault_report/domain/entity/fault_report.dart';
import 'package:return_assistant/features/fault_report/domain/interface/port/fault_server.dart';
import 'package:return_assistant/features/fault_report/domain/value_object/fault_part.dart';
import 'package:riverpod/misc.dart';
import 'package:riverpod/riverpod.dart';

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
  late ProviderContainer container;
  late FaultReportNotifier notifier;
  late List<FaultReportState> seen;
  const chain = FaultReport('f', parts: {FaultPart.pedalOrChain});

  setUp(() {
    server = _Server();
    container = ProviderContainer.test(
      overrides: [
        faultServerProvider.overrideWithValue(server),
        faultReportProvider.overrideWith(
          () => FaultReportNotifier(newId: () => 'f'),
        ),
      ],
    );
    seen = [];
    container.listen(
      faultReportProvider,
      (_, state) => seen.add(state),
      fireImmediately: true,
    );
    notifier = container.read(faultReportProvider.notifier);
  });

  test('여러 곳을 고르고, 다시 누르면 뺀다', () {
    notifier
      ..toggle(FaultPart.brake)
      ..toggle(FaultPart.pedalOrChain)
      ..toggle(FaultPart.brake);
    expect(seen.last, const WritingReport(chain));
  });

  test('사진을 붙인 뒤 고른 곳을 바꾸거나 다시 찍어도 나머지는 그대로다', () async {
    notifier
      ..attach('a.jpg')
      ..toggle(FaultPart.pedalOrChain);
    expect(seen.last.report.photo, 'a.jpg');
    notifier.attach('b.jpg');
    const both = FaultReport(
      'f',
      parts: {FaultPart.pedalOrChain},
      photo: 'b.jpg',
    );
    expect(seen.last, const WritingReport(both));
    unawaited(notifier.send());
    notifier.attach('c.jpg');
    await server.answer(Failure.unreachable);
    expect(seen.last, const ReportNotSent(both));
  });

  test('아무 곳도 고르지 않으면 보내지 않는다', () async {
    await notifier.send();
    expect(seen.last, const WritingReport(FaultReport('f')));
    expect(server.sent, isEmpty);
  });

  test('보내는 동안 다시 누르거나 고쳐도 한 번만 보낸다', () async {
    notifier.toggle(FaultPart.pedalOrChain);
    unawaited(notifier.send());
    unawaited(notifier.send());
    notifier.toggle(FaultPart.brake);
    expect(seen.last, const SendingReport(chain));
    await server.answer(null);
    expect(seen.last, const ReportSent(chain));
    await notifier.send();
    expect(server.sent, [chain]);
  });

  for (final why in Failure.values) {
    test('${why.name}: 실패하면 고른 내용을 두고 같은 번호로 다시 보낸다', () async {
      notifier.toggle(FaultPart.pedalOrChain);
      unawaited(notifier.send());
      await server.answer(why);
      expect(seen.last, const ReportNotSent(chain));
      unawaited(notifier.send());
      await server.answer(null);
      expect(seen.last, const ReportSent(chain));
      expect(server.sent, [chain, chain]);
    });
  }

  test('화면을 닫은 뒤에 온 답은 오류를 내지 않는다', () async {
    notifier.toggle(FaultPart.pedalOrChain);
    unawaited(notifier.send());
    container.dispose();
    await server.answer(null);
    expect(seen.last, const SendingReport(chain));
  });

  test('닫았다 다시 열면 번호가 다른 새 신고를 쓴다', () async {
    final app = ProviderContainer.test();
    final ids = <String>{};
    for (var i = 0; i < 2; i++) {
      final screen = app.listen(faultReportProvider, (_, _) {});
      expect(screen.read().report.parts, isEmpty);
      ids.add(screen.read().report.id);
      app.read(faultReportProvider.notifier).toggle(FaultPart.brake);
      screen.close();
      await app.pump();
    }
    expect(ids, hasLength(2));
  });

  test('서버를 넣지 않으면 까닭을 알리고 멈춘다', () {
    expect(
      () => ProviderContainer.test().read(faultServerProvider),
      throwsA(
        isA<ProviderException>().having(
          (e) => '${e.exception}',
          '까닭',
          contains('faultServerProvider'),
        ),
      ),
    );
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
