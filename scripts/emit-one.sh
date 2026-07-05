#!/usr/bin/env bash
#
# emit-one.sh — 특정 종류·티어의 개별 문제 생성 (스테이지 삽입·특별 콘텐츠용)
#
# puzzle-forge `emit-one` 을 감싸 release 빌드 → 생성 → 유일해·티어 검증까지 돌린다.
# 챕터(20문제 프로필) 단위인 build-stages.sh 와 달리, 딱 필요한 문제만 뽑는다.
# 산출물은 dist/singles/<kind>-<tier>.json (PuzzleDefinition 배열)이다.
#
# 사용법:
#   scripts/emit-one.sh <kind> <tier> [count] [seed]
#     kind   hashi|takuzu|shikaku|nurikabe|slitherlink|easyasabc|starbattle|hitori
#     tier   veryEasy|easy|medium|hard|veryHard (대소문자 무시)
#     count  개수 (기본 1)
#     seed   기본 시드 (선택 — 재현용)
#   OUT_DIR 환경변수로 출력 경로 변경 (기본 dist/singles)
#
# 예:
#   scripts/emit-one.sh shikaku veryhard        # 시카쿠 veryHard 1개
#   scripts/emit-one.sh hitori hard 5           # 히토리 hard 5개
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [[ $# -lt 2 ]]; then
    echo "사용법: scripts/emit-one.sh <kind> <tier> [count] [seed]"
    echo "  kind: hashi|takuzu|shikaku|nurikabe|slitherlink|easyasabc|starbattle|hitori"
    echo "  tier: veryEasy|easy|medium|hard|veryHard (대소문자 무시)"
    exit 1
fi

KIND="$1"; TIER="$2"; COUNT="${3:-1}"; SEED="${4:-}"
OUT_DIR="${OUT_DIR:-$ROOT/dist/singles}"
BIN="$ROOT/.build/release/puzzle-forge"

echo "==> Puzzle-Forge 개별 문제 생성: $KIND $TIER ×$COUNT"

echo "==> swift build -c release"
swift build -c release
mkdir -p "$OUT_DIR"

# seed 인자는 있을 때만 넘긴다(위치 인자라 outDir 뒤에 온다).
if [[ -n "$SEED" ]]; then
    "$BIN" emit-one "$KIND" "$TIER" "$COUNT" "$OUT_DIR" "$SEED"
else
    "$BIN" emit-one "$KIND" "$TIER" "$COUNT" "$OUT_DIR"
fi
