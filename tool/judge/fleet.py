"""회사의 이용 기록 자리에 둔 가짜. 기기 번호와 위치를 지어낸다.

우리는 위치를 모으지 않는다. 실제로 쓰려면 find가 반납 번호로 회사 기록을
찾게 바꾼다. 화면에는 늘 「가상」이라고 함께 적는다.
"""

SPOTS = ("공원 입구", "버스 정류장 옆", "상가 앞", "학교 담장 옆")


def find(shot_id: str) -> dict:
    seed = int(shot_id[-8:], 16)
    street = seed // 9000 % 90 + 1
    return {
        "number": f"{seed % 9000 + 1000}",
        "place": f"견본동 {street}번길 {SPOTS[seed % len(SPOTS)]}",
    }
