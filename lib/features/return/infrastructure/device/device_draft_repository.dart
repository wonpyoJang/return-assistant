import 'package:return_assistant/core/result.dart';

import '../../domain/entity/return_draft.dart';
import '../../domain/interface/repository/draft_repository.dart';
import '../dto/draft_dto.dart';
import 'draft_client.dart';

/// 휴대폰에 보관한다. 보관은 앱이 꺼질 때를 대비한 것이라, 실패해도 알리지
/// 않고 하던 반납을 이어 가게 한다. 까닭은 로그에 남아 있다.
class DeviceDraftRepository implements DraftRepository {
  DeviceDraftRepository(this._client);

  final DraftClient _client;

  /// 읽지 못한 기록은 이어 갈 수 없으므로 없는 것으로 본다.
  @override
  Future<ReturnDraft?> load() async => switch (await _client.read()) {
    Ok(value: final dto) => dto?.toDraft(),
    Failed() => null,
  };

  @override
  Future<void> save(ReturnDraft draft) => _client.write(DraftDto.of(draft));

  @override
  Future<void> clear() => _client.remove();
}
