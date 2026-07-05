# Puzzle-Forge

DailyPuzzle iOS 앱을 위한 퍼즐 **생성기 / 솔버 / 콘텐츠 빌더** 도구입니다.
스테이지(레벨) 모드용 카탈로그와, Cloudflare에 올릴 데일리 퍼즐 JSON을 생성합니다.

앱(`DailyPuzzle`)과는 **코드 의존성이 없습니다.** 오직 JSON 파일로만 연결됩니다.

```
Puzzle-Forge (생성) ──*.json──▶ DailyPuzzle (소비)
```

## 구성

| 타깃 | 설명 |
|---|---|
| `PuzzleKit` | 도메인 모델 · 솔버 · 직렬화 계약 (순수 Foundation, 플랫폼 중립) |
| `PuzzleForgeCore` | 8종 퍼즐 생성기 · 난이도 평가기 · 카탈로그/데일리 빌더 |
| `PuzzleForge` | CLI 진입점 (executable `puzzle-forge`) |

## 빌드 / 테스트

```bash
swift build
swift test
```

## 사용법

콘텐츠 빌드는 `scripts/`의 래퍼 스크립트를 쓴다 — release 빌드 + 생성 + 유일해 전수 검증을
한 번에 돌리고 산출물을 `dist/`(gitignore됨)에 모은다. 앱 복사·R2 업로드는 하지 않고 명령을 안내한다.

```bash
# 스테이지 카탈로그 (앱 번들용) — 8종, 5챕터. dist/stages/ 에 생성 + 검증
# 챕터 단위(1챕터 = 20문제 고정 프로필). N = 챕터 수.
scripts/build-stages.sh
scripts/build-stages.sh 3 hitori   # hitori만, 3챕터

# 날짜별 데일리 (Cloudflare R2용) — dist/daily/ 에 생성 + 검증. 대화형(종 수·구성·난이도).
scripts/build-daily.sh                                  # 프롬프트로 옵션 입력
scripts/build-daily.sh 2026-08-01 30 --tiers veryHard   # 비대화형(플래그)

# 개별 문제 (챕터 프로필과 무관) — dist/singles/<kind>-<tier>.json
scripts/emit-one.sh shikaku veryhard 3
```

스크립트 상세는 [scripts/README.md](scripts/README.md) 참고. 아래 CLI를 직접 호출할 수도 있다.

```bash
# 스테이지 카탈로그 + 데일리 풀 생성 (전체 종류, 5챕터)
swift run puzzle-forge catalog ./out

# 특정 종류만, 챕터 수 지정
swift run puzzle-forge catalog ./out shikaku 3

# 날짜 범위 데일리 파일 생성 (Cloudflare 업로드용)
# 기본: 하루 3종 랜덤 회전, 퍼즐마다 hard~veryHard 랜덤
swift run puzzle-forge daily 2026-06-23 30 ./out/daily
swift run puzzle-forge daily 2026-06-23 30 ./out/daily --kinds shikaku,hitori --tiers veryHard

# 개별 문제 생성 (종류·티어 지정, 유일해 검증)
swift run puzzle-forge emit-one shikaku veryHard 3 ./out/singles
```

## 생성기 구현 현황

| 종류 | 생성기 | 비고 |
|---|---|---|
| takuzu, shikaku, hashi, nurikabe, slitherlink, easyasabc, starbattle, hitori | ✅ | 8종 전부 QV 완료 (유일해 100% 검증) |

퍼즐별 QV 정책 문서: `Sources/PuzzleForgeCore/{Hashi,Nurikabe,Slitherlink,Hitori}/README.md`

## JSON 포맷

3가지 컨테이너가 있고, 안의 `PuzzleDefinition`만 종류별로 다릅니다.

**스테이지 카탈로그** `stages-{kind}.json`:
```json
{ "kind": "shikaku", "chapters": [
  { "chapter": 1, "title": "...", "stages": [
    { "index": 1, "definition": { /* PuzzleDefinition */ } } ] } ] }
```

**데일리 풀** `daily-{kind}.json` (앱 번들 fallback):
```json
{ "kind": "takuzu", "puzzles": [ { /* PuzzleDefinition */ } ] }
```

**날짜별 데일리** `daily/YYYY-MM-DD.json` (Cloudflare R2 업로드):
```json
{ "schemaVersion": 1, "day": "2026-06-23", "puzzles": [ { /* PuzzleDefinition */ } ] }
```

**`PuzzleDefinition` 공통 봉투:**
```json
{ "schemaVersion": 1, "id": "...", "kind": "<kind>",
  "difficulty": "veryEasy|easy|...", "payload": { /* 종류별 */ } }
```

종류별 `payload`:

| kind | payload |
|---|---|
| `takuzu` | `{ size, givens: ["1.011.",…], constraints: [{ar,ac,br,bc,kind:"equal\|different"}] }` |
| `shikaku` | `{ size, clues: [{row,col,area}] }` |
| `hashi` | `{ size, islands: [{row,col,required}] }` |
| `nurikabe` | `{ size, clues: [{row,col,count}] }` |
| `slitherlink` | `{ size, clues: [{row,col,count}] }` (count 0–3) |
| `easyasabc` | `{ size, letters, top:[Int?], bottom:[…], left:[…], right:[…] }` (null=단서없음) |
| `starbattle` | `{ size, stars, regions: [[Int]] }` (행단위 2D, 값=영역id) |
| `hitori` | `{ size, numbers: [[Int]] }` (행단위 2D 숫자격자) |

JSON 키는 알파벳 정렬(`.sortedKeys`)로 인코딩됩니다.
