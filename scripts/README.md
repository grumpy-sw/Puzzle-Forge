# scripts — 콘텐츠 빌드 스크립트

`puzzle-forge` CLI를 감싸 **release 빌드 → 생성 → 검증**을 한 번에 돌리는 셸 스크립트다.
두 스크립트 모두 산출물을 로컬 `dist/`(gitignore됨)에 모을 뿐, 앱 복사·원격 업로드는 하지 않는다
(외부 경로·자격증명이 필요 없어 안전하다). 마지막 단계는 스크립트가 명령을 안내한다.

## build-stages.sh — 스테이지 카탈로그 (앱 번들용)

```bash
scripts/build-stages.sh [chapters] [kind]
```

- `chapters` 챕터 수 (기본 5)
- `kind` 특정 종류만 (기본 `all` = 8종 전부)
- `OUT_DIR` 환경변수로 출력 경로 변경 (기본 `dist/stages`)

동작: `catalog` 로 종류별 `stages-<kind>.json`(스테이지 카탈로그) + `daily-<kind>.json`(앱 번들
fallback 풀 30문제)을 생성하고, `verify-<kind>-catalog` 로 전 스테이지 유일해·티어 일치를 전수
검증한다. 실패 스테이지가 하나라도 있으면 비정상 종료(exit 1)한다.

```bash
scripts/build-stages.sh          # 8종, 5챕터
scripts/build-stages.sh 3        # 8종, 3챕터
scripts/build-stages.sh 5 hitori # hitori만
```

→ 검증 통과 후 `dist/stages/*.json` 을 앱 콘텐츠 폴더에 복사한다(수동).

## build-daily.sh — 날짜별 데일리 (Cloudflare R2용, 대화형)

실행하면 아래를 **대화형으로** 묻는다(엔터 = 기본값, TTY 아니면 전부 기본값):

| 항목 | 기본값 |
|------|--------|
| 시작 날짜 (yyyy-MM-dd) | 오늘 (UTC) |
| 일수 | 30 |
| 하루 퍼즐 종 수 | 3 |
| 구성 | 랜덤 회전 (또는 종류 직접 지정) |
| 난이도 티어 풀 | `hard,veryHard` (퍼즐마다 이 풀에서 랜덤) |

플래그로 넘겨 **비대화형**으로도 쓸 수 있다(CI·자동화용):

```bash
scripts/build-daily.sh                                            # 전부 프롬프트/기본값
scripts/build-daily.sh 2026-08-01 30 --count 3 --tiers hard,veryHard
scripts/build-daily.sh 2026-08-01 30 --kinds shikaku,hitori,hashi --tiers veryHard
```

- `--count N` 랜덤 회전으로 N종 (구성=랜덤)
- `--kinds a,b,c` 종류 직접 지정 (순서대로, `--count` 무시)
- `--tiers t1,t2,…` 난이도 풀 — 퍼즐마다 (날짜·종류 결정적) 랜덤으로 하나를 고른다. 원소가 하나면 고정.
- `OUT_DIR` 환경변수로 출력 경로 변경 (기본 `dist/daily`)

동작: `daily` 로 `dist/daily/YYYY-MM-DD.json` 을 날짜마다 생성한다. 각 파일은 선택된 종류를 위 티어
풀에서 고른 난이도로, 유일해(+측정기 있으면 티어)까지 검증해 담는다. 날짜(+종류)가 시드라 재현 가능하다.
생성 후 파일 수·비어있음·JSON 파싱을 검사한다.

→ 생성 후 `dist/daily/*.json` 을 R2 버킷의 `daily/` 프리픽스로 업로드한다(수동):

```bash
BUCKET=<your-r2-bucket>
for f in dist/daily/*.json; do
  wrangler r2 object put "$BUCKET/daily/$(basename "$f")" --file "$f" --remote
done
```

## emit-one.sh — 개별 문제 생성 (스테이지 삽입·특별 콘텐츠용)

챕터(20문제 프로필) 단위인 `build-stages.sh` 와 달리, **특정 종류·티어의 문제만** 필요한 개수만큼 뽑는다.

```bash
scripts/emit-one.sh <kind> <tier> [count] [seed]
```

- `kind` `hashi|takuzu|shikaku|nurikabe|slitherlink|easyasabc|starbattle|hitori`
- `tier` `veryEasy|easy|medium|hard|veryHard` (대소문자 무시)
- `count` 개수 (기본 1), `seed` 재현용 기본 시드 (선택)
- `OUT_DIR` 환경변수로 출력 경로 변경 (기본 `dist/singles`)

```bash
scripts/emit-one.sh shikaku veryhard      # 시카쿠 veryHard 1개
scripts/emit-one.sh hitori hard 5         # 히토리 hard 5개
```

→ 산출물 `dist/singles/<kind>-<tier>.json` 은 유일해·티어 검증된 `PuzzleDefinition` **배열**이다.
스테이지 카탈로그에 손으로 끼워 넣거나 특별 콘텐츠로 쓴다.

## 생성 단위 메모

- **스테이지**(`build-stages.sh`)는 **챕터 단위**다. 한 챕터 = 20문제 고정 프로필
  (veryEasy 2 / easy 3 / medium 6 / hard 6 / veryHard 3, 쉬운 티어 → 어려운 티어 순).
  `build-stages.sh N` = 종당 N챕터 × 20스테이지.
- **개별 한 문제**가 필요하면 `emit-one.sh` 를 쓴다(챕터 프로필과 무관하게 원하는 종류·티어·개수).

## 검증 방식 메모

- 스테이지: `verify-<kind>-catalog` 가 실패 스테이지마다 `✗` 를 찍으므로, 스크립트는 `✗` 유무로
  성공/실패를 판정한다.
- 데일리: 유일해·티어는 `DailyBuilder` 가 생성 단계에서 이미 강제(verify + rate 통과분만 적재)하므로,
  스크립트는 파일 수·유효 JSON 만 확인한다. JSON 린트는 `json_pp`(Perl, macOS 기본) → `python3`
  순으로 시도한다(둘 다 없으면 린트 생략). `null` 단서를 표현 못 하는 `plutil` 은 쓰지 않는다.
