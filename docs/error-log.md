# 오류 기록 꺼내기

앱이 예상하지 못한 오류를 만나면 휴대폰에 20개까지 남긴다. 무엇을 왜 남기는지는 [결정 기록](decisions.md)에 있다.

## 아이폰

개발용으로 서명해 설치한 앱만 된다. `기기`는 `xcrun devicectl list devices`에 나오는 번호다.

```bash
xcrun devicectl device copy from --device 기기 \
  --domain-type appDataContainer \
  --domain-identifier dev.sample.returnAssistant \
  --source Library/Preferences/dev.sample.returnAssistant.plist \
  --destination build/app.plist
plutil -extract errors raw build/app.plist
```

같은 파일에 최근 검색어와 끝내지 못한 반납도 있다. 남에게 보내지 않는다.

## 스택 읽기

설치 안내대로 만든 앱은 이름과 줄 번호가 앱 밖에 있다. 그 빌드의 `build/symbols/`로 되돌린다. 다음 빌드가 덮어쓰므로, 설치한 빌드의 것은 따로 보관한다.

```bash
flutter symbolize -d build/symbols/app.ios-arm64.symbols -i stack.txt
```

`stack.txt`에는 기록의 `stack`을 줄바꿈까지 풀어 적는다.

안드로이드에서 꺼내는 방법은 아직 확인하지 않았다.
