#!/bin/bash
# 키체인의 Gemini 키를 Vercel에 넣고 다시 배포한다. 키는 화면에 나오지 않는다.
set -euo pipefail
# 바로가기로 불러도 이 파일이 있는 폴더에서 돈다.
cd "$(dirname "$(realpath "$0")")"

key=$(security find-generic-password -s gemini-api-key -w) || {
  echo "키체인에 gemini-api-key가 없습니다." >&2
  exit 1
}
[ -n "$key" ] || { echo "키가 비어 있습니다." >&2; exit 1; }

# 실패하면 까닭을 보인다. 혹시 섞여 나올 키는 가린다.
run() {
  local out code=0
  out=$("$@" 2>&1) || code=$?
  [ "$code" = 0 ] && return
  echo "실패했습니다 (종료 코드 $code)" >&2
  echo "${out//"$key"/(키)}" >&2
  exit "$code"
}

echo "1/2 키를 넣는 중"
run vercel env add GEMINI_API_KEY production --sensitive --force --yes \
  < <(printf %s "$key")

echo "2/2 다시 배포하는 중"
run vercel deploy --prod --yes </dev/null
echo "끝났습니다."
