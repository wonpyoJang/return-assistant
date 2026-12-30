import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/parking_log_link.dart';
import 'package:return_assistant/features/parking_log/application/parking_log_parts.dart';
import 'package:return_assistant/features/parking_log/infrastructure/fake/memory_parking_log.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';

void main() {
  late MemoryParkingLog log;
  late ParkingLogLink link;

  setUp(() {
    log = MemoryParkingLog();
    final linkProvider = Provider(ParkingLogLink.new);
    final app = ProviderContainer.test(
      overrides: [parkingLogRepositoryProvider.overrideWithValue(log)],
    );
    link = app.read(linkProvider);
  });

  Future<List<int?>> scores() async {
    await pumpEventQueue();
    final records = await log.load(20);
    return [for (final record in records!.records) record.score];
  }

  void add(Set<ParkingIssue>? issues) => link.add(
    ReturnDraft(returnId: 'a', pressedAt: DateTime.utc(2026), issues: issues),
    const Receipt(minutes: 13, fare: 1750),
  );

  test('앱이 모르는 문제가 섞이면 점수를 매기지 않는다', () async {
    add({ParkingIssue.road, ParkingIssue.otherPlace});
    expect(await scores(), [null]);
  });

  test('늦은 답에 앱이 모르는 문제가 섞여도 점수를 적지 않는다', () async {
    add(null);
    link.correct('a', {ParkingIssue.otherPosture});
    expect(await scores(), [null]);
    link.correct('a', {ParkingIssue.fallen});
    expect(await scores(), [90]);
  });
}
