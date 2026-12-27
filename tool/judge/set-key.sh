#!/bin/bash
# 키체인의 Gemini 키를 Vercel에 넣고 다시 배포한다. 키는 화면에 나오지 않는다.
set -euo pipefail
cd "$(dirname "$0")"

key=$(security find-generic-password -s gemini-api-key -w) || {
  echo "키체인에 gemini-api-key가 없습니다." >&2
  exit 1
}
[ -n "$key" ] || { echo "키가 비어 있습니다." >&2; exit 1; }

echo "1/2 키를 넣는 중"
printf %s "$key" |
  vercel env add GEMINI_API_KEY production --sensitive --force >/dev/null

echo "2/2 다시 배포하는 중"
vercel deploy --prod --yes >/dev/null
echo "끝났습니다."
