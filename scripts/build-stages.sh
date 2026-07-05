#!/usr/bin/env bash
#
# build-stages.sh — 스테이지 카탈로그 JSON 생성 (앱 번들용)
#
# puzzle-forge `catalog` 를 감싸 release 빌드 → 생성 → 유일해 전수 검증까지 한 번에 돌린다.
# 산출물은 dist/stages/ 에 모이며, 앱에는 사용자가 직접 복사한다(이 스크립트는 복사하지 않음).
#
# 생성 파일 (kind = hashi/takuzu/shikaku/nurikabe/slitherlink/easyasabc/starbattle/hitori):
#   stages-<kind>.json   스테이지 카탈로그 (챕터 × 스테이지)
#   daily-<kind>.json    데일리 풀 (앱 번들 fallback 30문제)
#
# 사용법:
#   scripts/build-stages.sh [chapters] [kind]
#     chapters  챕터 수 (기본 5)
#     kind      특정 종류만 (기본 all = 8종 전부)
#   OUT_DIR 환경변수로 출력 경로 변경 가능 (기본 dist/stages)
#
# 예:
#   scripts/build-stages.sh            # 8종, 5챕터
#   scripts/build-stages.sh 3          # 8종, 3챕터
#   scripts/build-stages.sh 5 hitori   # hitori만, 5챕터
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

CHAPTERS="${1:-5}"
KIND="${2:-all}"
OUT_DIR="${OUT_DIR:-$ROOT/dist/stages}"
BIN="$ROOT/.build/release/puzzle-forge"

ALL_KINDS=(hashi takuzu shikaku nurikabe slitherlink easyasabc starbattle hitori)

echo "==> Puzzle-Forge 스테이지 빌드"
echo "    chapters=$CHAPTERS  kind=$KIND  out=$OUT_DIR"

# 1) release 빌드 (생성·검증 속도)
echo "==> swift build -c release"
swift build -c release

# 2) 출력 폴더를 깨끗이 비우고 생성 (오래된 파일 잔존 방지)
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

# 3) 카탈로그 생성 — kind=all 이면 종류 인자를 nil로 흘려 8종 전부 생성.
#    ('all'은 유효한 PuzzleKind rawValue가 아니라 nil로 파싱되어 전체 생성으로 동작한다.)
echo "==> 생성"
"$BIN" catalog "$OUT_DIR" "$KIND" "$CHAPTERS"

# 4) 유일해 전수 검증 — verify-<kind>-catalog 는 실패 스테이지마다 '✗' 를 찍는다.
if [[ "$KIND" == "all" ]]; then
    KINDS=("${ALL_KINDS[@]}")
else
    KINDS=("$KIND")
fi

echo "==> 검증"
fail=0
for k in "${KINDS[@]}"; do
    file="$OUT_DIR/stages-$k.json"
    if [[ ! -f "$file" ]]; then
        echo "    ✗ $k: stages-$k.json 없음"
        fail=1
        continue
    fi
    out="$("$BIN" "verify-$k-catalog" "$file")"
    if echo "$out" | grep -q '✗'; then
        echo "    ✗ $k 검증 실패:"
        echo "$out" | grep '✗' | sed 's/^/        /'
        fail=1
    else
        # 요약 줄만 뽑아 보여준다 (예: "verify-hitori-catalog: 100 stages, 0 non-unique, 0 size mismatch")
        summary="$(echo "$out" | grep "verify-$k-catalog:")"
        echo "    ✓ $summary"
    fi
done

if [[ "$fail" -ne 0 ]]; then
    echo "==> 검증 실패 — 위 스테이지를 확인하세요. 산출물은 신뢰할 수 없습니다."
    exit 1
fi

echo "==> 완료. 산출물: $OUT_DIR"
ls -1 "$OUT_DIR" | sed 's/^/      /'
echo ""
echo "다음 단계 (수동): stages-*.json 과 daily-*.json 을 앱 번들의 콘텐츠 폴더에 복사하세요."
echo "  예: cp \"$OUT_DIR\"/stages-*.json \"$OUT_DIR\"/daily-*.json <앱>/Resources/Content/"
