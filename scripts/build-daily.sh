#!/usr/bin/env bash
#
# build-daily.sh — 날짜별 데일리 퍼즐 JSON 생성 (Cloudflare R2 업로드용, 대화형)
#
# puzzle-forge `daily` 를 감싸 release 빌드 → 날짜 범위 생성 → 산출물 검증까지 돌린다.
# 산출물은 dist/daily/ 에 YYYY-MM-DD.json 으로 모이며, 업로드는 사용자가 별도로 한다
# (이 스크립트는 업로드하지 않는다 — 자격증명·버킷 불필요).
#
# 실행하면 아래를 대화형으로 묻는다(엔터 = 기본값). TTY가 아니면 전부 기본값으로 진행한다.
#   - 시작 날짜 (기본 오늘, UTC)
#   - 일수 (기본 30)
#   - 하루 퍼즐 종 수 (기본 3)
#   - 구성: 랜덤 회전 / 종류 직접 지정 (기본 랜덤)
#   - 난이도 티어 풀 (기본 hard,veryHard — 퍼즐마다 이 풀에서 랜덤)
#
# 플래그로 바로 넘겨 비대화형 실행도 가능:
#   scripts/build-daily.sh 2026-08-01 30 --count 3 --tiers hard,veryHard
#   scripts/build-daily.sh 2026-08-01 30 --kinds shikaku,hitori,hashi --tiers veryHard
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

OUT_DIR="${OUT_DIR:-$ROOT/dist/daily}"
BIN="$ROOT/.build/release/puzzle-forge"

# 엔터 = 기본값. TTY 아니면 즉시 기본값 (CI 안전).
ask() { # ask VAR "프롬프트" "기본값"
    local __var="$1" __prompt="$2" __def="$3" __ans=""
    if [ -t 0 ]; then read -rp "$__prompt [$__def]: " __ans || true; fi
    printf -v "$__var" '%s' "${__ans:-$__def}"
}

# --- 옵션 수집: 위치인자(시작일·일수)와 플래그(--count/--kinds/--tiers)를 먼저 받고, 없으면 프롬프트 ---
START=""; DAYS=""; COUNT=""; KINDS=""; TIERS=""
positional=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --count) COUNT="$2"; shift 2 ;;
        --kinds) KINDS="$2"; shift 2 ;;
        --tiers) TIERS="$2"; shift 2 ;;
        *) positional+=("$1"); shift ;;
    esac
done
[[ ${#positional[@]} -ge 1 ]] && START="${positional[0]}"
[[ ${#positional[@]} -ge 2 ]] && DAYS="${positional[1]}"

# 플래그로 안 준 값만 대화형으로 묻는다.
[[ -z "$START" ]] && ask START "시작 날짜 (yyyy-MM-dd)" "$(date -u +%Y-%m-%d)"
[[ -z "$DAYS"  ]] && ask DAYS  "일수" "30"

if [[ -z "$KINDS" && -z "$COUNT" ]]; then
    ask COMP "구성 - (r)랜덤 회전 / (m)직접 선택" "r"
    if [[ "$COMP" == m* ]]; then
        ask KINDS "종류 쉼표구분 (hashi,takuzu,shikaku,nurikabe,slitherlink,easyasabc,starbattle,hitori)" "shikaku,hitori,hashi"
    else
        ask COUNT "하루 퍼즐 종 수" "3"
    fi
fi
[[ -z "$TIERS" ]] && ask TIERS "난이도 티어 풀 (쉼표구분, 퍼즐마다 랜덤)" "hard,veryHard"

echo "==> Puzzle-Forge 데일리 빌드"
echo "    start=$START  days=$DAYS  tiers=$TIERS  $([[ -n "$KINDS" ]] && echo "kinds=$KINDS" || echo "count=${COUNT:-3}")  out=$OUT_DIR"

# 1) release 빌드
echo "==> swift build -c release"
swift build -c release

# 2) 출력 폴더 초기화
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

# 3) 생성 — 구성에 따라 --kinds 또는 --count 를 넘긴다.
echo "==> 생성"
CLI_ARGS=(daily "$START" "$DAYS" "$OUT_DIR" --tiers "$TIERS")
if [[ -n "$KINDS" ]]; then
    CLI_ARGS+=(--kinds "$KINDS")
else
    CLI_ARGS+=(--count "${COUNT:-3}")
fi
"$BIN" "${CLI_ARGS[@]}"

# 4) 산출물 검증 — 파일 수·비어있음·유효 JSON.
#    (유일해·티어는 DailyBuilder 가 생성 단계에서 이미 강제한다.)
echo "==> 검증"
count="$(find "$OUT_DIR" -maxdepth 1 -name '*.json' | wc -l | tr -d ' ')"
if [[ "$count" -ne "$DAYS" ]]; then
    echo "    ✗ 파일 수 불일치: $count 개 (기대 $DAYS 개)"
    exit 1
fi

# JSON 파서 선택 — json_pp(Perl, macOS 기본) 우선, python3 폴백. null 값을 처리해야 하므로
# plutil(-convert)은 쓰지 않는다(plist XML은 null을 표현 못 해 유효 JSON도 거부).
json_check() {
    if command -v json_pp >/dev/null 2>&1; then json_pp < "$1" >/dev/null 2>&1
    elif command -v python3 >/dev/null 2>&1; then python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$1" >/dev/null 2>&1
    else return 2
    fi
}

fail=0
lint=1
for f in "$OUT_DIR"/*.json; do
    if [[ ! -s "$f" ]]; then
        echo "    ✗ 빈 파일: $(basename "$f")"; fail=1; continue
    fi
    json_check "$f"
    case "$?" in
        0) ;;
        2) lint=0 ;;
        *) echo "    ✗ JSON 파싱 실패: $(basename "$f")"; fail=1 ;;
    esac
done
if [[ "$lint" -eq 0 ]]; then
    echo "    ⚠ json_pp/python3 없음 — JSON 린트 건너뜀 (파일 수·비어있음만 확인)"
fi

if [[ "$fail" -ne 0 ]]; then
    echo "==> 검증 실패 — 산출물을 신뢰할 수 없습니다."
    exit 1
fi

echo "    ✓ $count 개 파일, 모두 유효 JSON"
echo "==> 완료. 산출물: $OUT_DIR"
echo ""
echo "다음 단계 (수동): R2 버킷의 daily/ 프리픽스로 업로드하세요."
echo "    BUCKET=<your-r2-bucket>"
echo "    for f in \"$OUT_DIR\"/*.json; do"
echo "      wrangler r2 object put \"\$BUCKET/daily/\$(basename \"\$f\")\" --file \"\$f\" --remote"
echo "    done"
