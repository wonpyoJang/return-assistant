import '../../domain/value_object/verdict.dart';

typedef NoticeWords = ({String title, String body});

/// 늦은 답을 푸시로 알려 달라는 부탁. 이름과 모양은
/// `tool/judge/api/notice.py`를 따른다.
class NoticeRequestDto {
  const NoticeRequestDto({
    required this.photoId,
    required this.device,
    required this.notices,
  });

  final String photoId;

  /// 애플이 준 푸시 주소.
  final String device;
  final Map<ParkingIssue, NoticeWords> notices;

  Map<String, Object?> toJson() => {
    'id': photoId,
    'device': device,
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
