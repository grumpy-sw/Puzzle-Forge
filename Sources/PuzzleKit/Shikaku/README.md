# Shikaku — 보드 · 검증 엔진(Solver)

Shikaku 퍼즐의 **보드·엔진·검증 엔진(솔버)** 이 위치한 디렉토리다.
이 문서는 **검증 엔진(`ShikakuSolver`)의 탐색 방식과 가지치기 알고리즘**, 그리고
기존 구현을 **first-empty-cell 방식으로 개선한 내용**을 정리한다.

> **퍼즐 규칙**: 격자를 빈틈이나 겹침 없이 직사각형으로 분할한다. 각 단서(숫자)는
> 정확히 하나의 직사각형 안에 포함되어야 하며, 그 직사각형의 넓이는 단서 숫자와 같아야 한다.

---

## 1. 구성 요소와 레이어

Shikaku 코드는 책임에 따라 두 패키지로 나뉜다.

| 컴포넌트 | 위치 | 역할 |
|----------|------|------|
| `ShikakuBoard` / `ShikakuEngine` / `ShikakuDefinition` | `PuzzleKit/Shikaku/` | 보드 타입·규칙·직렬화 |
| **`ShikakuSolver`** | **`PuzzleKit/Shikaku/`** | **유일해 검증을 위한 백트래킹 솔버** |
| `ShikakuGenerator` | `PuzzleForgeCore/` | 보드 생성 (랜덤 직사각형 분할 → 단서 부여) |
| `ShikakuDifficultyRater` | `PuzzleForgeCore/` | 풀이 난이도 측정 (CSP 제약 전파, 진단 전용) |
| `shikakuSpec` / `shikakuTier` | `PuzzleForgeCore/StandardContent.swift` | 티어별 생성 설정과 (크기 × 기법) → 티어 분류 |

> 이 문서는 `ShikakuSolver`의 탐색 알고리즘 변경만 다룬다.
> 생성기·난이도 측정기·티어 정책은 진단 결과 병목이나 이상 징후가 확인되지 않아 변경하지 않았다.

---

## 2. 검증 엔진 — `ShikakuSolver`

`solutionCount(board, limit:)`는 보드를 빈틈이나 겹침 없이 분할하는 모든 경우의 수를
`limit`까지 계산한다. 유일해 검증은 `limit: 2`로 호출하여 해가 정확히 하나인지 확인한다.

### 후보 생성

각 단서마다 **"그 단서를 정확히 하나만 포함하면서 넓이가 일치하는"** 모든 직사각형을
미리 계산해 `candidateRects`를 만든다.

후보가 하나도 없는 단서는 곧바로 해가 존재하지 않는 것으로 판단한다.

핵심 불변식은 다음과 같다.

> **하나의 후보 직사각형은 정확히 하나의 단서에만 속한다.**

다른 단서를 함께 포함하는 직사각형은 후보 생성 단계에서 제외되기 때문이다.

### 탐색 — first-empty-cell

```
place(covered):
  (r, c) ← 첫 번째 빈 칸
  빈 칸이 없으면 → 유효한 해 1개

  for rect in (r,c)를 덮는 후보들:
      겹치면 skip
      rect 배치
      place(covered)
      되돌리기
```

탐색은 항상 **좌상단부터 첫 번째 빈 칸**을 선택하고,
그 칸을 덮을 수 있는 후보 직사각형만 시도한다.

모든 해에서는 해당 칸이 반드시 어떤 직사각형으로 덮여야 하므로,
채울 방법이 없는 분기는 즉시 종료된다.

### 정확성

후보 직사각형은 각각 하나의 단서에만 대응하므로 직사각형과 단서는 항상 1:1 관계를 유지한다.

첫 번째 빈 칸이 존재하지 않는 순간은 모든 칸이 겹침 없이 덮인 상태이며,
이는 모든 단서가 정확히 하나의 직사각형에 배치된 상태와 동치다.
따라서 별도의 "모든 단서를 배치했는가" 검사는 필요하지 않다.

같은 단서를 두 번 사용하는 경우에도 해당 단서 칸이 이미 덮여 있으므로
겹침 검사에서 자동으로 제거된다.

---

## 3. 개선 내용 — clue-order → first-empty-cell

### 이전 구현 (clue-order 백트래킹)

기존 구현은 단서를 **고정된 순서**(`clueIndex`)대로 하나씩 배치했다.

```
place(clueIndex):
  clueIndex == 단서 수 → isFullyCovered? → 해

  for rect in candidates[clueIndex]:
      겹치면 skip
      rect 배치
      place(clueIndex + 1)
      되돌리기
```

문제는 어떤 단서도 덮을 수 없는 빈 칸이 중간에 생기더라도,
모든 단서를 배치한 뒤에야 `isFullyCovered`에서 실패를 확인한다는 점이다.

특히 후보가 많이 겹치는 **8×8(maxDim=3)** 보드에서는 이러한 불필요한 탐색이 크게 증가했다.

### 현재 구현 (first-empty-cell)

단서 순서 기반 탐색을 제거하고,
셀에서 후보 직사각형으로 접근하는 역인덱스(`cellCandidates`)를 미리 구성한다.

이후 탐색은 첫 번째 빈 칸을 기준으로 해당 칸을 덮는 후보만 시도한다.

빈 칸을 더 이상 덮을 수 없는 순간 탐색이 종료되므로,
불가능한 분기를 매우 이른 시점에서 제거할 수 있다.

---

## 4. 성능 개선

### `sweep-shikaku` (300개 표본)

| 티어 | 보드 | 생성 평균(ms) | 생성 최대(ms) |
|------|------|--------------:|--------------:|
| veryHard | 8×8 | 3.6 → **0.4** | 55.0 → **2.5** |

- 평균 약 **9배**, 최대 시간은 약 **22배** 단축되었다.
- `accept / non-unique / mismatch` 분포는 변경 전후 완전히 동일했다.
- 해 개수 역시 변경되지 않음을 확인하여 탐색 알고리즘만 개선되었음을 검증했다.
- `ShikakuTierTests` 실행 시간도 **3.08s → 0.85s**로 단축되었다.

> 변경 범위는 `PuzzleKit/Shikaku/ShikakuSolver.swift` 한 파일뿐이다.

---

## 5. 난이도 곡선과 생성 분포

제품 티어는 **보드 크기 + 생성 파라미터(maxDim)** 로 정의한다.

생성된 퍼즐은 `ShikakuDifficultyRater`로 측정하며,
목표 티어와 일치하는 경우에만 카탈로그에 포함한다.

### 티어별 생성 설정 (`shikakuSpec`)

| 티어 | 보드 | 생성 설정 | maxDim | 허용 기법 |
|------|------|-----------|:------:|-----------|
| veryEasy | 5×5 | `.easy` | 5 | singletons / elimination |
| easy | 6×6 | `.easy` | 6 | singletons |
| medium | 6×6 | `.medium` | 4 | elimination |
| hard | 7×7 | `.hard` | 3 | elimination 이상 |
| veryHard | 8×8 | `.hard` | 3 | 모든 기법(가정법 포함) |

추론 기법은

```
singletons
    ↓
elimination
    ↓
hypothesis
```

순으로 난도가 높아진다.

6×6에서는 가정법을 허용하지 않으며,
8×8에서는 어떤 추론 기법이 필요하더라도 veryHard로 분류한다.

### 생성 수율 (`sweep-shikaku 300`)

| 티어 | 채택 | non-unique | mismatch | 수율 | 채택당 재시도 |
|------|-----:|-----------:|---------:|-----:|--------------:|
| veryEasy | 300 | 0 | 0 | 100% | 1.0 |
| easy | 211 | 0 | 89 | 70% | 1.4 |
| medium | 153 | 0 | 147 | 51% | 2.0 |
| hard | 174 | 0 | 126 | 58% | 1.7 |
| veryHard | 300 | 0 | 0 | 100% | 1.0 |

- **non-unique는 0건**으로 생성기는 항상 유일해 퍼즐을 생성했다.
- 가장 낮은 수율도 51%(medium) 수준으로 채택당 평균 약 두 번의 생성만 필요했다.
- 생성기와 티어 정책은 충분한 성능을 보여 변경하지 않았다.

---

## 6. 향후 개선 후보

현재 최대 실행 시간은 약 **2.5ms**로 오프라인 카탈로그 생성에는 충분하다.

다음 최적화는 9×9 이상을 지원할 경우에만 의미가 있어 보류했다.

- **도달 불가 칸 조기 감지**
  - first-empty-cell만으로도 대부분의 병목이 제거되어 현재 보드에서는 효과가 크지 않다.
- **동적 MRV(Minimum Remaining Values)**
  - 정적 정렬은 측정 결과 성능 향상이 없었다.
  - 동적 MRV는 더 큰 보드에서만 효과가 있을 것으로 판단했다.

---

## 7. 진단 도구

| 명령 | 용도 |
|------|------|
| `puzzle-forge rate-shikaku [count]` | 티어별 난이도 분포, 유일해 여부, 1×1 단서 존재 여부 출력 |
| `puzzle-forge verify-shikaku-catalog [path]` | `stages-shikaku.json`의 티어, 유일해, 1×1 단서 부재 여부를 전수 검사 |

> `sweep-shikaku`는 이번 성능 개선 효과를 측정하기 위해 일시적으로 추가한 도구이며,
> 측정 완료 후 제거했다. 필요하면 동일한 방식으로 다시 추가할 수 있다.

---

## 8. 파일 맵

```
PuzzleKit/Shikaku/
├── ShikakuBoard.swift       보드 타입·규칙
├── ShikakuEngine.swift      플레이 엔진
├── ShikakuDefinition.swift  직렬화
├── ShikakuPuzzles.swift     내장 샘플
├── ShikakuSolver.swift      유일해 검증 엔진 (first-empty-cell)
└── README.md                이 문서

관련 디렉토리
PuzzleForgeCore/ShikakuGenerator.swift        생성기
PuzzleForgeCore/ShikakuDifficultyRater.swift  난이도 측정기 (진단 전용)
PuzzleForgeCore/StandardContent.swift         shikakuSpec / shikakuTier
PuzzleForge/main.swift                        rate / verify-shikaku CLI
```
