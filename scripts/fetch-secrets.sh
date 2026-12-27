#!/usr/bin/env bash
# AWS Secrets Manager의 poppang/prod/ios 값을 Projects/App/Secrets.xcconfig에 넣는다.
# - 값은 화면에 출력하지 않는다.
# - AWS에 없는 줄(SWAGGER_ID 같은 개인 설정, 주석)은 그대로 둔다.
# - AWS 키 이름 중 iOS가 다르게 쓰는 것은 iOS 이름으로 바꿔 넣는다.
# 사용법: make secrets  (또는 scripts/fetch-secrets.sh [대상 파일])
set -euo pipefail

SECRET_ID="${SECRET_ID:-poppang/prod/ios}"
REGION="${AWS_REGION:-ap-northeast-2}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="${1:-$ROOT/Projects/App/Secrets.xcconfig}"

command -v aws >/dev/null 2>&1 || { echo "AWS CLI가 없습니다. 'brew install awscli' 후 'aws login'으로 로그인해 주세요." >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "jq가 없습니다. 'brew install jq'로 설치해 주세요." >&2; exit 1; }

umask 077
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if ! aws secretsmanager get-secret-value --secret-id "$SECRET_ID" --region "$REGION" \
    --query SecretString --output text > "$WORK/secret.json"; then
    echo "$SECRET_ID 를 읽지 못했습니다. 'aws login'으로 로그인했는지, 이 시크릿을 읽을 권한이 있는지 확인해 주세요." >&2
    exit 1
fi

jq -e 'type == "object" and all(.[]; type == "string" and (contains("\n") | not))' "$WORK/secret.json" >/dev/null \
    || { echo "$SECRET_ID 의 형식이 예상과 다릅니다 (문자열 값만 든 JSON이어야 합니다)." >&2; exit 1; }

# AWS 이름 → Secrets.xcconfig 이름. 나머지 키는 이름 그대로 넣는다.
# xcconfig는 `//`부터 주석으로 읽으므로 값 속 `//`는 `/$()/`로 바꿔 끊기지 않게 한다.
jq -r '
    {"NAVER_MAP_CLIENT_ID": "NMFClientID", "GOOGLE_CLIENT_ID": "GIDClientID", "GOOGLE_URL_SCHEME": "GoogleURLScheme"} as $rename
    | to_entries[]
    | "\($rename[.key] // .key)\t\(.value | gsub("//"; "/$()/"))"
' "$WORK/secret.json" > "$WORK/values.tsv"

mkdir -p "$(dirname "$TARGET")"
[ -f "$TARGET" ] && SOURCE="$TARGET" || SOURCE=/dev/null
awk '
    NR == FNR {
        tab = index($0, "\t"); key = substr($0, 1, tab - 1)
        value[key] = substr($0, tab + 1); order[++count] = key
        next
    }
    {
        key = $0
        if (key !~ /=/ || key ~ /^[ \t]*(\/\/|#)/) { print; next }
        sub(/^[ \t]+/, "", key); sub(/[ \t]*=.*$/, "", key)
        if (key in value) {
            if (!(key in written)) { print key " = " value[key]; written[key] = 1 }
            next
        }
        print
    }
    END {
        for (i = 1; i <= count; i++) if (!(order[i] in written)) print order[i] " = " value[order[i]]
    }
' "$WORK/values.tsv" "$SOURCE" > "$WORK/Secrets.xcconfig"

mv "$WORK/Secrets.xcconfig" "$TARGET"
echo "${TARGET#"$ROOT"/} 에 $SECRET_ID 의 키 $(wc -l < "$WORK/values.tsv" | tr -d ' ')개를 넣었습니다: $(cut -f1 "$WORK/values.tsv" | paste -sd, - | sed 's/,/, /g')"
echo "GoogleService-Info.plist는 AWS에 없으니 따로 받아 Projects/App/Resources/에 두세요."
