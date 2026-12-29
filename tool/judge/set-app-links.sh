#!/bin/bash
# QR 링크가 앱을 열게 하는 값 두 개를 Vercel에 넣고 다시 배포한다.
# 둘 다 공개되는 값이지만 사람마다 달라 저장소에는 적지 않는다.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"

team=$(security find-certificate -c "Apple Development" -p |
  openssl x509 -noout -subject -nameopt multiline |
  awk -F' = ' '/organizationalUnitName/{print $2; exit}')
[[ $team =~ ^[A-Z0-9]{10}$ ]] || {
  echo "이 맥에서 애플 개발 팀을 찾지 못했습니다." >&2
  exit 1
}
# 안드로이드 앱은 아직 이 맥의 디버그 키로 서명한다(build.gradle.kts).
cert=$(keytool -list -v -alias androiddebugkey -storepass android \
  -keystore ~/.android/debug.keystore 2>/dev/null |
  awk '/SHA256:/{print $2; exit}')
[[ $cert =~ ^([0-9A-F]{2}:){31}[0-9A-F]{2}$ ]] || {
  echo "이 맥에서 안드로이드 서명 키를 찾지 못했습니다." >&2
  exit 1
}
[ "${1:-}" != --check ] || { echo "두 값을 찾았습니다."; exit 0; }

run() {
  "$@" >/dev/null 2>&1 || {
    echo "실패했습니다: ${*:1:4}" >&2
    exit 1
  }
}

put() {
  run vercel env add "$1" production --force --yes < <(printf %s "$2")
}

echo "1/2 값을 넣는 중"
put APNS_TEAM_ID "$team"
put ANDROID_CERT_SHA256 "$cert"

echo "2/2 다시 배포하는 중"
run vercel deploy --prod --yes </dev/null
echo "끝났습니다."
