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

```bash
# 스테이지 카탈로그 + 데일리 풀 생성 (전체 종류, 5챕터)
swift run puzzle-forge catalog ./out

# 특정 종류만, 챕터 수 지정
swift run puzzle-forge catalog ./out shikaku 3

# 날짜 범위 데일리 파일 생성 (Cloudflare 업로드용)
swift run puzzle-forge daily 2026-06-23 30 ./out/daily
```

## 생성기 구현 현황

| 종류 | 생성기 | 비고 |
|---|---|---|
| takuzu, shikaku, hashi, nurikabe, slitherlink, easyasabc, starbattle | ✅ | |
| hitori | ❌ 미구현 | 현재 튜토리얼(손제작)만 제공. `StandardContent.swift`의 `fatalError` 참조. |

> ⚠️ `dailyRotation`이 `hitori`를 포함하는 시드에서는 데일리 생성이 중단됩니다.
> Hitori 생성기 구현이 다음 우선 작업입니다.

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
