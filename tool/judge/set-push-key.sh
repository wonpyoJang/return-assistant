#!/bin/bash
# 애플 푸시 키(.p8)를 Vercel에 넣고 다시 배포한다. 키는 화면에 나오지 않는다.
# 쓰는 법: set-push-key.sh ~/Downloads/AuthKey_<키 번호>.p8
set -euo pipefail
file=$(realpath "${1:?받은 AuthKey_….p8 파일을 적어 주세요}")
cd "$(dirname "$(realpath "$0")")"

[[ $(basename "$file") =~ ^AuthKey_([A-Z0-9]{10})\.p8$ ]] || {
  echo "파일 이름이 AuthKey_<키 번호>.p8이 아닙니다." >&2
  exit 1
}
key_id=${BASH_REMATCH[1]}
openssl pkey -in "$file" -noout 2>/dev/null || {
  echo "키 파일을 읽을 수 없습니다." >&2
  exit 1
}
team=$(security find-certificate -c "Apple Development" -p |
  openssl x509 -noout -subject -nameopt multiline |
  awk -F' = ' '/organizationalUnitName/{print $2; exit}')
[[ $team =~ ^[A-Z0-9]{10}$ ]] || {
  echo "이 맥에서 애플 개발 팀을 찾지 못했습니다." >&2
  exit 1
}

# 도구가 실패한 까닭에 키가 섞일 수 있어 내용은 보이지 않는다.
run() {
  "$@" >/dev/null 2>&1 || {
    echo "실패했습니다: ${*:1:4}" >&2
    exit 1
  }
}

put() {
  run vercel env add "$1" production --sensitive --force --yes
}

echo "1/2 키를 넣는 중"
put APNS_KEY <"$file"
put APNS_KEY_ID < <(printf %s "$key_id")
put APNS_TEAM_ID < <(printf %s "$team")

echo "2/2 다시 배포하는 중"
run vercel deploy --prod --yes </dev/null
echo "끝났습니다. 키 파일은 다시 받을 수 없으니 안전한 곳에 보관하세요."
