import '../../domain/value_object/verdict.dart';

/// 푸시 주소와, 그것을 준 쪽을 서버가 고를 이름.
typedef PushAddress = ({String device, PushOs os});

/// 이름은 `tool/judge/api/notice.py`의 `SENDERS`를 따른다.
enum PushOs { ios, android }

typedef NoticeWords = ({String title, String body});

/// 늦은 답을 푸시로 알려 달라는 부탁. 이름과 모양은
/// `docs/landing.md`를 따른다.
class NoticeRequestDto {
  const NoticeRequestDto({
    required this.photoId,
    required this.to,
    required this.link,
    required this.notices,
  });

  final String photoId;

  final PushAddress to;

  /// 알림을 누르면 열 화면의 주소.
  final String link;
  final Map<ParkingIssue, NoticeWords> notices;

  Map<String, Object?> toJson() => {
    'id': photoId,
    'device': to.device,
    'os': to.os.name,
    'link': link,
    'notices': {
      for (final MapEntry(key: issue, value: words) in notices.entries)
        ?serverName(issue): {'title': words.title, 'body': words.body},
    },
  };

  /// `tool/judge/testset.py`의 `ISSUES`와 같은 이름. 옮길 것이 없으면
  /// null이다.
  static String? serverName(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => 'tactile',
    ParkingIssue.crosswalk => 'crosswalk',
    ParkingIssue.road => 'road',
    ParkingIssue.fallen => 'fallen',
    ParkingIssue.noVehicle => null,
  };
}
