# Slitherlink — 생성 · 검증 · 품질 보증(QV)

Slitherlink 퍼즐의 **생성기**가 위치한 디렉토리다.
이 문서는 Slitherlink 퍼즐의 **품질 보증(Quality Verification, QV)** 정책을 정리한다.

> **퍼즐 규칙**: 점 격자의 변을 이어 하나의 닫힌 고리를 그린다. 각 숫자 칸은 그 칸을 둘러싼
> 네 변 중 정확히 숫자만큼이 선이어야 한다. 선은 분기(Y자)·꼬리 없이 정확히 하나의 폐곡선을 이룬다.

---

## 1. 구성 요소와 역할

| 컴포넌트 | 위치 | 역할 | QV에서 |
|----------|------|------|--------|
| `SlitherlinkGenerator` | `PuzzleForgeCore/Slitherlink/` | 보드 생성 (안/밖 분할 → 경계 고리 → 전체 단서 → 탐욕 솎기) | **생성** |
| `SlitherlinkSolver` | `PuzzleKit/Slitherlink/` | 해 개수 계산을 통한 **유일해 검증** (제약 전파 + 끝점 잇기 서브투어 차단) | **검증** |
| `slitherlinkSpec` / `slitherlinkTier` | `PuzzleForgeCore/StandardContent.swift` | 티어별 생성 설정(크기·단서 하한 비율)과 기하 기반 티어 분류(크기) | **생성** |

난이도 측정기(rater)는 **없다.** 다섯 티어가 모두 다른 크기라 크기만으로 티어가 결정된다(§2).

생성 절차: ① 격자 칸을 안/밖으로 무작위 분할(안쪽 영역 점진 성장) → 경계가 곧 고리.
② 경계가 단일 폐곡선인지 엔진으로 검증. ③ 각 칸의 숫자를 경계 변 수에서 역산해 **전체 단서**
보드를 만든다(구성상 그 고리를 만족). ④ 유일해를 유지하는 동안만 단서를 무작위 제거(탐욕 솎기,
하한 비율까지).

폴백: 시도를 소진하면 빈 단서 보드를 돌려준다 — 크기는 정상이고 유일해가 아니므로
`verify`가 걸러낸다(누리카베·스타배틀의 "유일해인 샘플 폴백" 구멍이 여기엔 없다).

---

## 2. 난이도 곡선 — 크기 1축 + 단서 하한 보조 노브

난이도의 1차 축은 **보드 크기**다. 다섯 티어가 모두 다른 크기라 크기가 곧 티어다.
보조 노브 `clueFloorFraction`(남길 단서 비율 하한): 쉬운 티어는 단서를 더 많이 남겨(촘촘)
추론 사슬을 짧게, 어려운 티어는 더 솎아 사슬을 길게 한다.

탐욕 솎기의 성질(Easy as ABC와 동일): 생성기는 유일해가 깨지기 직전까지 제거하므로
`clueFloorFraction`은 "단서를 더 **남겨** 쉽게"로만 작동한다. 실측에서 모든 티어의 단서 수가
하한에 정확히 붙는다(§6) — 즉 하한이 곧 단서 수를 결정한다.

### 티어별 생성 설정 (`slitherlinkSpec`)

| 티어 | 보드 | 단서 하한 비율 | 실측 단서 (평균) |
|------|------|---------------|-----------------|
| veryEasy | 5×5 | 0.52 | 13.0 / 25 |
| easy | 6×6 | 0.46 | 17.0 / 36 |
| medium | 7×7 | 0.42 | 21.0 / 49 |
| hard | 8×8 | 0.40 | 26.1 / 64 |
| veryHard | 9×9 | 0.38 | 31.0 / 81 |

### 티어 판정 (`slitherlinkTier`, 순수 기하)

| 크기 | → 티어 |
|------|--------|
| 5 | veryEasy |
| 6 | easy |
| 7 | medium |
| 8 | hard |
| 9 | veryHard |
| 그 외 | nil (→ 재생성) |

---

## 3. 생성 파이프라인 (QV 보장의 핵심)

```
"medium 줘"
   │
   ├─ 생성   SlitherlinkGenerator(7×7, 하한 0.42)       ← slitherlinkSpec(medium)
   ├─ 검증   SlitherlinkSolver.hasUniqueSolution?       ← verify: 유일해 강제
   ├─ 분류   slitherlinkTier(크기 7) == medium?         ← rate: 티어 검증 (기하)
   │
   └─ 모두 통과 → JSON에 'medium' 티어 기록
       하나라도 실패 → 시드를 변경해 재생성 (CatalogBuilder, 최대 200회)
```

1. **유일해(Uniqueness)** — 모든 퍼즐은 해가 정확히 하나이다. (`SlitherlinkSolver`)
2. **티어 정확성(Tier correctness)** — 부여된 티어가 실제 크기와 일치한다. (`slitherlinkTier`)

데일리 빌더(`DailyBuilder`)도 같은 verify + rate 검사를 거친다(medium 고정).

---

## 4. 솔버 신뢰성 — 유일해 판정의 근거

`SlitherlinkSolver`는 휴리스틱이 아니라 **완전 탐색**이다:

- 매 분기마다 확정 추론(숫자 칸 잔여/점 차수 규칙)을 고정점까지 전파한 뒤 남는 변만 이진 분기한다.
- 작은 고리(서브투어)는 끝점 잇기(union of path endpoints)로 차단 — 같은 경로의 두 끝을 잇는
  변은 열린 경로가 그것 하나뿐일 때만 허용하므로, 완성된 해는 항상 정확히 하나의 고리다.
- `limit: 2`로 두 번째 해를 찾는 즉시 멈춘다 — `solutionCount == 1`은 정확한 명제다.

생성기의 ③ 단계(전체 단서)는 구성상 유효 해를 보장하므로, 솔버는 "해가 있는가"가 아니라
"해가 하나뿐인가"만 판정한다.

---

## 5. 진단 도구 (재캘리브레이션용)

| 명령 | 용도 |
|------|------|
| `puzzle-forge rate-slitherlink [count]` | 티어별 생성 결과의 유일해 수율·단서 통계·시간 출력 |
| `puzzle-forge emit-slitherlink [size] [seed]` | 단일 보드의 단서 그리드·유일해 출력 (튜토리얼 보드 선정용) |
| `puzzle-forge verify-slitherlink-catalog [path]` | 생성된 `stages-slitherlink.json`의 유일해·크기 일치 전수 검사 |

---

## 6. 측정 결과 (현행 정책 기준, 2026-07)

`rate-slitherlink 40` — 티어별 유일해 수율·단서 통계

| 티어 | 유일해 | 평균 단서 | 40개 생성 시간 |
|------|--------|----------|---------------|
| veryEasy | 40/40 | 13.0 / 25 | 0.03s |
| easy | 40/40 | 17.0 / 36 | 0.03s |
| medium | 40/40 | 21.0 / 49 | 0.06s |
| hard | 40/40 | 26.1 / 64 | 0.13s |
| veryHard | 40/40 | 31.0 / 81 | 0.30s |

모든 티어에서 단서 수가 하한에 붙는다 = `clueFloorFraction`이 단서 수를 결정론적으로 제어한다.
수율 100%·최대 7.5ms/개로 재캘리브레이션(sweep) 없이 현행 곡선을 확정한다.

---

## 7. 파일 맵

```
PuzzleForgeCore/Slitherlink/
├── SlitherlinkGenerator.swift  생성기 (안/밖 분할 → 경계 고리)
└── README.md                   이 문서

관련 디렉토리
PuzzleKit/Slitherlink/                  보드·엔진·솔버·정의·내장 퍼즐
PuzzleForgeCore/StandardContent.swift   slitherlinkSpec / slitherlinkTier (티어 설정·분류)
PuzzleForge/main.swift                  rate/emit/verify-slitherlink CLI
```
