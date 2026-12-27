#!/bin/bash
# 관리 화면의 기본 관리자(admin) 비밀번호를 만들어 키체인과 Vercel에 넣고 다시 배포한다.
# 비밀번호는 화면에 보이지 않고 클립보드로만 나온다.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
name=return-judge-ops-password

if ! password=$(security find-generic-password -s "$name" -w 2>/dev/null); then
  # 이 값으로 로그인 쿠키도 서명하므로 찍어서 맞힐 수 없게 길게 만든다.
  password=$(openssl rand -hex 16)
  security add-generic-password -a "$USER" -s "$name" -w "$password"
fi

run() {
  local out code=0
  out=$("$@" 2>&1) || code=$?
  [ "$code" = 0 ] && return
  echo "실패했습니다 (종료 코드 $code)" >&2
  echo "${out//"$password"/(비밀번호)}" >&2
  exit "$code"
}

echo "1/2 비밀번호를 넣는 중"
run vercel env add OPS_PASSWORD production --sensitive --force --yes \
  < <(printf %s "$password")

echo "2/2 다시 배포하는 중"
run vercel deploy --prod --yes </dev/null
printf %s "$password" | pbcopy
echo "끝났습니다. 비밀번호를 복사해 두었으니 화면에 붙여 넣으세요."
