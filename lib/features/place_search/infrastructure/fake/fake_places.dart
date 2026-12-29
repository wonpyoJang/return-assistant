import '../../domain/entity/return_place.dart';

/// 지어낸 곳. 실제 장소의 이름처럼 서버가 주는 자료라 번역하지 않는다.
const fakePlaces = [
  ReturnPlace(
    'p1',
    name: '은행나무길 자전거 거치대',
    detail: '은행나무길 12, 별빛도서관 맞은편',
    meters: 240,
  ),
  ReturnPlace('p2', name: '별빛도서관 정문 옆', detail: '별빛로 3, 자전거 보관대', meters: 320),
  ReturnPlace('p3', name: '은행나무 공원 남문', detail: '공원 화장실 옆 거치대', meters: 410),
  ReturnPlace('p4', name: '은행나무 시장 뒤편', detail: '공영 주차장 안쪽', meters: 650),
  ReturnPlace('p5', name: '강변 산책로 입구', detail: '다리 아래 거치대', meters: 900),
];
