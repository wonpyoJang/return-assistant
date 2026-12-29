#!/bin/bash
# 구글 서비스 계정 키(.json)를 Vercel에 넣고 다시 배포한다. 키는 화면에
# 나오지 않는다. 쓰는 법: set-fcm-key.sh ~/Downloads/<받은 파일>.json
set -euo pipefail
file=$(realpath "${1:?받은 서비스 계정 .json 파일을 적어 주세요}")
cd "$(dirname "$(realpath "$0")")"

jq -e '.type == "service_account" and
  ([.project_id, .client_email, .private_key] | all(type == "string"))' \
  "$file" >/dev/null 2>&1 || {
  echo "서비스 계정 키 파일이 아닙니다." >&2
  exit 1
}

# 도구가 실패한 까닭에 키가 섞일 수 있어 내용은 보이지 않는다.
run() {
  "$@" >/dev/null 2>&1 || {
    echo "실패했습니다: ${*:1:4}" >&2
    exit 1
  }
}

echo "1/2 키를 넣는 중"
run vercel env add FCM_ACCOUNT production --sensitive --force --yes < <(
  jq -c '{project_id, client_email, private_key}' "$file"
)

echo "2/2 다시 배포하는 중"
run vercel deploy --prod --yes </dev/null
echo "끝났습니다. 키 파일은 안전한 곳에 보관하거나 지우세요."
