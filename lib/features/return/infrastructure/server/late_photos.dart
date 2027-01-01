import 'dart:async';

import 'package:return_assistant/core/result.dart';

import '../../domain/entity/parking_photo.dart';
import '../../domain/interface/port/return_log.dart';
import '../../domain/interface/repository/draft_repository.dart';
import '../../domain/interface/repository/late_photo_repository.dart';
import 'judge_client.dart';

/// 통신이 없어 판정받지 못한 사진을 반납이 끝난 뒤에 올린다. 운영팀이 나중에
/// 볼 수 있게 하려는 것이라, 늦게 온 판정은 이용자에게 알리지 않는다.
class LatePhotos {
  LatePhotos(
    this._client, {
    required this.photos,
    required this.drafts,
    required this.log,
  });

  final JudgeClient _client;
  final LatePhotoRepository photos;
  final DraftRepository drafts;
  final ReturnLog log;

  /// 읽고 고쳐 쓰는 일이 겹치면 번호를 잃으므로 차례대로 한다.
  Future<void> _last = Future.value();

  /// 서버가 이 요청을 아예 모를 때만 남긴다. 보내다 끊긴 사진은 이미 받았을
  /// 수 있다.
  static bool neverArrived(Failure why) =>
      why == Failure.unreachable || why == Failure.insecure;

  Future<void> keep(ParkingPhoto photo) {
    _inTurn(() async => photos.save([...await photos.load(), photo]));
    // 반납이 먼저 끝났으면 올릴 때가 이미 지났다.
    return send();
  }

  /// 아직 끝나지 않은 반납의 사진은 두었다가 올린다. 반납은 끝났어도 기록이
  /// 지워지기 전일 수 있어 [finished]로 끝난 반납을 알린다.
  Future<void> send({String? finished}) => _inTurn(() async {
    final waiting = await photos.load();
    if (waiting.isEmpty) return;
    final returning = (await drafts.load())?.returnId;
    for (final photo in waiting) {
      final id = photo.returnId;
      if (id == returning && id != finished) continue;
      if (await _arrived(photo)) {
        await photos.save([
          for (final other in await photos.load())
            if (other.id != photo.id) other,
        ]);
      }
    }
  });

  /// 더 올릴 까닭이 없으면 true다.
  Future<bool> _arrived(ParkingPhoto photo) async {
    final returnId = photo.returnId;
    final bytes = returnId == null ? null : await log.photo(returnId);
    if (bytes == null) return true;
    final reply = await _client.judge(
      bytes,
      photoId: photo.id,
      returnId: returnId,
    );
    return switch (reply) {
      Ok() => true,
      Failed(:final failure) => !neverArrived(failure),
    };
  }

  Future<void> _inTurn(Future<void> Function() job) =>
      _last = _last.then((_) => job());
}
