# Hashi — 생성 · 검증 · 품질 보증(QV)

Hashi 퍼즐의 **생성기**와 **난이도 측정기**가 위치한 디렉토리다.
이 문서는 Hashi 퍼즐의 **품질 보증(Quality Verification, QV)** 정책을 정리한다. 어떤 퍼즐을 생성하고, 어떤 품질을 보장하며, 그 품질을 어떻게 검증하고 재확인하는지를 설명한다.

> **퍼즐 규칙**: 격자 위의 섬(Island)들을 가로·세로 다리(Bridge, 두 섬 사이 최대 2개)로 연결한다.
> 각 섬의 숫자는 연결된 다리 수의 합과 같아야 한다. 다리는 서로 교차하거나 다른 섬을 관통할 수 없으며, 모든 섬은 하나의 네트워크로 연결되어야 한다.

---

## 1. 구성 요소와 역할

| 컴포넌트 | 위치 | 역할 | QV에서 |
|----------|------|------|--------|
| `HashiGenerator` | `PuzzleForgeCore/Hashi/` | 보드 생성 (시드 섬에서 다리를 뻗어 연결 그래프를 확장하고, 섬 숫자를 차수에서 계산) | **생성** |
| `HashiSolver` | `PuzzleKit/Hashi/` | 해 개수 계산을 통한 **유일해 검증** (순수 백트래킹) | **검증** |
| `hashiSpec` / `hashiTier` | `PuzzleForgeCore/StandardContent.swift` | 티어별 생성 설정(크기·섬 수)과 기하 기반 티어 분류(크기·밀도) | **생성** |
| `HashiDifficultyRater` | `PuzzleForgeCore/Hashi/` | 풀이에 필요한 최소 추론 기법 수준 측정 (CSP 제약 전파) | **진단 전용** |

세 컴포넌트는 서로 독립적으로 동작한다. 특히 `HashiSolver`(유일해 검증)와 `HashiDifficultyRater`(난이도 측정)는 서로 다른 목적을 가지며, 서로를 호출하지 않는다.

> ⚠️ **Rater는 생성 파이프라인에 포함되지 않는다.** 티어 분류는 `hashiTier`(순수 기하 기준)가 담당한다. `HashiDifficultyRater`는 난이도 곡선을 설계하거나 생성기 변경 이후 결과를 재검증할 때만 사용하는 진단 도구다(§4, §5 참고).

---

## 2. 난이도 곡선 — 크기 + 섬 밀도 2축

난이도는 **보드 크기**와 **섬 밀도(섬 개수)**만을 기준으로 결정한다.
추론 기법은 난이도 분류 기준으로 사용하지 않는다(이유는 §4 참고).

### 티어별 생성 설정 (`hashiSpec`)

| 티어 | 보드 | 목표 섬 수 |
|------|------|-----------|
| veryEasy | 5×5 | 5 |
| easy | 7×7 | 7 |
| medium | 7×7 | 10 |
| hard | 9×9 | 10 |
| veryHard | 9×9 | 12 |

보드 크기는 5·7·7·9·9로 고정되어 있다.
동일한 보드 크기(7×7 easy/medium, 9×9 hard/veryHard)는 섬 밀도로 구분한다.

### 티어 판정 밴드 (`hashiTier`, 순수 기하)

| 크기 | 섬 수 | → 티어 |
|------|-------|--------|
| 5 | (any) | veryEasy |
| 7 | ≤ 8 | easy |
| 7 | ≥ 9 | medium |
| 9 | ≤ 10 | hard |
| 9 | ≥ 11 | veryHard |

각 밴드는 서로 겹치지 않으므로 모든 보드는 정확히 하나의 티어로 결정된다.
또한 경계를 목표값보다 약간 여유 있게 설정하여(예: medium 목표 10, 판정 ≥9) 생성 과정에서 발생할 수 있는 섬 수의 작은 편차를 허용하고, 불필요한 재생성을 줄인다.

---

## 3. 생성 파이프라인 (QV 보장의 핵심)

```
"medium 줘"
   │
   ├─ 생성   HashiGenerator(7×7, 섬 10)        ← hashiSpec(medium)
   ├─ 검증   HashiSolver.hasUniqueSolution?    ← verify: 유일해 강제
   ├─ 분류   hashiTier(7×7, 섬N) == medium?    ← rate: 티어 검증 (기하)
   │
   └─ 모두 통과 → JSON에 'medium' 티어 기록
       하나라도 실패 → 시드를 변경해 재생성 (CatalogBuilder, 최대 200회)
```

이 과정을 통해 생성된 모든 스테이지는 다음 두 가지 품질을 항상 보장한다.

1. **유일해(Uniqueness)** — 모든 퍼즐은 해가 정확히 하나이다. (`HashiSolver`)
2. **티어 정확성(Tier correctness)** — 부여된 티어가 실제 크기·밀도 기준과 일치한다. (`hashiTier`)

---

## 4. 왜 추론 기법을 난이도 축으로 사용하지 않는가

`HashiDifficultyRater`는 난이도를 세 가지 추론 단계로 모델링한다.

- `degree` — 차수 구간 전파 + 교차 제거 (국소 추론)
- `connectivity` — 컷 엣지 강제 (연결성 추론)
- `hypothesis` — 가정법/귀류법 (가정 → 전파 → 모순 시 제거)

`sweep-hashi` 캘리브레이션 결과, 현재 생성기에서는 다음과 같은 분포를 보였다.

- **`connectivity`는 모든 밀도에서 거의 등장하지 않았다.** 대부분의 경우 `degree` 단계에서 이미 퍼즐이 해결되므로 독립적인 난이도 기준이 되지 못한다.
- **`hypothesis`는 모든 밀도에서 일부(약 10–20%)만 등장했다.** 섬 밀도에 따라 명확한 분포 구간이 형성되지 않아 안정적인 티어 기준으로 사용하기 어려웠다.

이전에는 `veryHard = hypothesis 필요` 정책을 사용했지만, 9×9·12섬 생성 시 40개 중 11개만 조건을 만족해 생성 수율이 약 25%까지 떨어졌다.

반면 크기와 섬 밀도만으로 분류하면 생성기가 목표 섬 수를 안정적으로 충족하며(실측 평균 = 목표값), 40개 모두 목표 티어를 만족했고 유일해 생성 수율도 약 95% 이상을 유지했다.

> 결론적으로 난이도의 1차 기준은 **측정이 쉽고 생성 수율이 안정적으로 보장되는 크기와 섬 밀도**로 정의한다.
> 추론 기법은 난이도 분류 기준이 아니라, 생성기 변경 이후 분포를 측정하고 검증하기 위한 진단 지표로만 사용한다.

---

## 5. 진단 도구 (재캘리브레이션용)

생성기 설정을 변경하거나(`hashiSpec` 조정), 난이도 정책을 다시 검토할 때 아래 CLI를 이용해 분포를 재측정한다.

| 명령 | 용도 |
|------|------|
| `puzzle-forge rate-hashi [count]` | 티어별 생성 결과의 분류 일치율, 유일해 여부, 평균 섬 수와 추론 기법 분포(`tech[]`) 출력 |
| `puzzle-forge sweep-hashi [size] [count]` | 동일 크기에서 섬 수를 증가시키며 기법 분포와 유일해가 안정적으로 유지되는 구간 탐색 (티어 경계 결정에 사용) |
| `puzzle-forge emit-hashi [size] [islands] [seed]` | 단일 보드의 섬 배치, 유일해 여부, 난이도 기법, 정답(다리 배치) 출력 (튜토리얼 보드 선정용) |
| `puzzle-forge verify-hashi-catalog [path]` | 생성된 `stages-hashi.json`의 티어와 유일해 여부를 전수 검사 |

`rate-hashi`, `sweep-hashi`, `emit-hashi`의 난이도 분석은 모두 `HashiDifficultyRater`가 수행한다.
Rater는 생성기 변경 이후 난이도 분포를 다시 측정하고 검증하기 위해 유지된다.

---

## 6. 측정 결과 (현행 정책 기준)

`rate-hashi 40` — 요청 티어 대비 기하 분류 결과

| 요청 | 적중 | 평균 섬 수 | non-unique |
|------|------|-----------|-----------|
| veryEasy | 40/40 | 5.0 | 0 |
| easy | 40/40 | 7.0 | 0 |
| medium | 40/40 | 10.0 | 0 |
| hard | 40/40 | 10.0 | 0 |
| veryHard | 40/40 | 12.0 | 1 (verify 단계에서 재생성으로 제거) |

`verify-hashi-catalog` (5챕터 / 100스테이지)

- tier mismatch: **0**
- non-unique: **0**

유일해가 안정적으로 유지되는 구간(`sweep-hashi`)은 다음과 같다.

- 7×7: 약 11섬까지 non-unique 거의 0
- 9×9: 약 13섬까지 non-unique 거의 0

현재 생성 설정(최대 12섬)은 모두 이 구간 안에 포함된다.
13섬 이상부터는 non-unique 발생률이 급격히 증가한다.

---

## 7. 파일 맵

```
PuzzleForgeCore/Hashi/
├── HashiGenerator.swift        생성기
├── HashiDifficultyRater.swift  난이도 측정기 (진단 전용)
└── README.md                   이 문서

관련 디렉토리
PuzzleKit/Hashi/                        보드·엔진·솔버·정의·내장 퍼즐
PuzzleForgeCore/StandardContent.swift   hashiSpec / hashiTier (티어 설정·분류)
PuzzleForge/main.swift                  rate/sweep/emit/verify-hashi CLI
```
