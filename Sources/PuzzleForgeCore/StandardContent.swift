import PuzzleKit

/// 현재 지원하는 세 종류의 생성·검증 클로저를 한곳에 모은다.
/// 새 퍼즐을 추가하면 여기에 종류를 더한다.
///
/// 제품 난이도는 `StageTier`(5단계)다. **난이도는 고정 칸 수로 정의한다** — 단서가 많을수록 쉽다.
/// 추론 깊이(`maxTechnique`)는 천장: 추측(가정법)은 최고 티어(veryHard)에서만 허용한다.
/// 타쿠즈는 티어를 (보드 크기, 힌트 후보 수, 목표 고정 칸 수, 추론 천장)으로 풀어 생성한다.
public enum StandardContent {

    /// 타쿠즈 티어 → (보드 크기, 힌트 후보 수, 목표 고정 칸 수, 추론 천장).
    /// 곡선("보통"): 6×6=36칸 기준 easy 20 / medium 16 / hard 12. 4×4=10, 8×8=26.
    /// 천장: veryEasy=기본, easy~hard=줄전수추론(추측 없음), veryHard=가정법(추측 허용).
    static func takuzuSpec(
        _ tier: StageTier
    ) -> (size: Int, hints: Int, targetGivens: Int, maxTechnique: TakuzuDifficultyRater.Technique) {
        switch tier {
        case .veryEasy: (4, 2, 10, .basic)
        case .easy:     (6, 3, 20, .lineEnumeration)
        case .medium:   (6, 4, 16, .lineEnumeration)
        case .hard:     (6, 4, 12, .lineEnumeration)
        case .veryHard: (8, 6, 26, .hypothesis)
        }
    }

    /// 측정된 보드를 어느 티어로 분류할지 — 크기 + 고정 칸 구간 + 추론 천장. 사다리에 없으면 nil(→ 재생성).
    /// 구간은 겹치지 않게 잡아, 생성기가 목표보다 너무 쉽게(단서가 많게) 멈추면 다른 티어로 새어
    /// nil이 되고 재생성된다. 이것이 곡선을 목표 근처로 강제한다.
    public static func takuzuTier(
        size: Int, givens: Int, technique: TakuzuDifficultyRater.Technique
    ) -> StageTier? {
        switch size {
        case 4:
            return technique <= .basic ? .veryEasy : nil
        case 6:
            guard technique <= .lineEnumeration else { return nil }  // 6×6은 추측 금지
            switch givens {
            case 18...: return .easy
            case 15...17: return .medium
            case ...14: return .hard
            default: return nil
            }
        case 8:
            return .veryHard  // 8×8은 가정법까지 허용
        default:
            return nil
        }
    }

    /// 시카쿠 티어 → (보드 크기, 생성기 난이도 노브). 크기 사다리 5·6·6·7·8.
    /// 생성기 `Difficulty`는 조각 크기 상한(maxDimension) 노브다: easy=조각 큼→단서 적음→
    /// 단일 후보(singletons), medium=maxDim 4, hard=maxDim 3→단서 많음→상위 기법 필요.
    static func shikakuSpec(_ tier: StageTier) -> (size: Int, difficulty: Difficulty) {
        switch tier {
        case .veryEasy: (5, .easy)
        case .easy:     (6, .easy)
        case .medium:   (6, .medium)
        case .hard:     (7, .hard)
        case .veryHard: (8, .hard)
        }
    }

    /// 측정된 보드(크기 + 필요한 최소 추론 기법)를 어느 티어로 분류할지. 사다리에 없으면 nil(→ 재생성).
    /// 밴드를 겹치지 않게 잡아 생성기가 목표를 벗어나면 새어 nil이 되고 재생성된다 = 곡선 강제.
    public static func shikakuTier(
        size: Int, technique: ShikakuDifficultyRater.Technique
    ) -> StageTier? {
        switch size {
        case 5:
            return technique <= .elimination ? .veryEasy : nil
        case 6:
            switch technique {
            case .singletons:  return .easy
            case .elimination: return .medium
            case .hypothesis:  return nil   // 6×6은 추측(가정법) 금지
            }
        case 7:
            return technique >= .elimination ? .hard : nil  // 너무 쉬우면(단일 후보만) 재생성
        case 8:
            return .veryHard
        default:
            return nil
        }
    }

    /// 하시 티어 → (보드 크기, 목표 섬 수). 크기 사다리 5·7·7·9·9(사용자 확정).
    ///
    /// 캘리브레이션 결과(`sweep-hashi`): 이 생성기·측정기 조합에서 실제로 도달하는 추론 기법은
    /// **degree(국소 전파)와 hypothesis(가정법) 둘뿐**이다 — connectivity(컷엣지)는 사실상
    /// 결정 기법이 되지 못한다(분포 0). 또 12섬↑부터 유일해가 급격히 깨진다. 그래서 난이도 곡선의
    /// 1차 축을 **보드 크기 + 섬 밀도**로, 최상위에서만 **가정법**을 얹는다(NYT/Almanac 하시도 크기로 스케일).
    ///  - veryEasy 5×5: 작고 성김 (degree)
    ///  - easy 7×7·섬7 / medium 7×7·섬10: 같은 크기에서 밀도로 구분 (둘 다 degree)
    ///  - hard 9×9·섬10: 더 큰 보드 (degree)
    ///  - veryHard 9×9·섬11: 가정법 필요 (hypothesis)
    /// 생성기는 난이도를 직접 못 맞추므로, 카탈로그가 `hashiTier`로 측정 후 목표 밴드까지 재생성한다.
    static func hashiSpec(_ tier: StageTier) -> (size: Int, islands: Int) {
        switch tier {
        case .veryEasy: (5, 5)
        case .easy:     (7, 7)
        case .medium:   (7, 10)
        case .hard:     (9, 10)
        case .veryHard: (9, 12)   // 가정법 수율↑(11섬 ~8% → 12섬 ~17%); 유일해는 재생성이 거른다
        }
    }

    /// 측정된 보드(크기 + 섬 수 + 필요한 최소 추론 기법)를 어느 티어로 분류할지. 사다리에 없으면 nil(→ 재생성).
    /// 밴드를 겹치지 않게 잡아, 목표를 벗어난 생성물이 새어 nil이 되고 재생성된다 = 곡선 강제.
    /// connectivity는 분포상 나오지 않지만(위 주석), 케이스는 명시적으로 처리한다(나오면 degree와
    /// 같은 비-가정법 밴드로 본다).
    public static func hashiTier(
        size: Int, islands: Int, technique: HashiDifficultyRater.Technique
    ) -> StageTier? {
        switch size {
        case 5:
            // 5×5는 가정법 없이 풀려야 veryEasy. 가정법 필요하면 너무 어려움 → 재생성.
            switch technique {
            case .degree, .connectivity: return .veryEasy
            case .hypothesis:            return nil
            }
        case 7:
            // 7×7은 가정법 금지(너무 어려움). 섬 밀도로 easy/medium 구분.
            switch technique {
            case .degree, .connectivity: return islands <= 8 ? .easy : .medium
            case .hypothesis:            return nil
            }
        case 9:
            // 9×9는 비-가정법=hard, 가정법=veryHard.
            switch technique {
            case .degree, .connectivity: return .hard
            case .hypothesis:            return .veryHard
            }
        default:
            return nil
        }
    }

    /// 누리카베 티어 → (보드 크기, 바다 비율, 최대 섬 크기). 크기 사다리 7·8·9·10·12(사용자 확정).
    ///
    /// 난이도의 1차 축은 **보드 크기**다 — 다섯 티어가 모두 다른 크기라 크기만으로 티어가 정해진다.
    /// 보조 노브: 큰 보드일수록 섬을 크게(섬 수↓ = 단서↓ = 추론 사슬↑) 허용해 체감 난이도를 높인다.
    /// 측정기(`rate`)를 따로 두지 않으므로 카탈로그는 요청 티어를 그대로 스탬프하고 유일해만 강제한다.
    public static func nurikabeSpec(_ tier: StageTier) -> (size: Int, seaFraction: Double, maxIslandSize: Int) {
        // 신뢰성·속도 우선(v1): 바다 비율을 높이고 섬을 작게 제한해 단서가 촘촘해지면
        // 유일해가 흔해지고 솔버가 빨라져 오프라인 생성이 빠르고 안정적이다. 작은 섬 위주라
        // 다소 쉬운 편이지만 valid·unique는 보장된다. (난이도 곡선의 1차 축은 보드 크기.)
        switch tier {
        case .veryEasy: (6,  0.60, 3)
        case .easy:     (7,  0.62, 3)
        case .medium:   (8,  0.64, 3)
        case .hard:     (9,  0.66, 3)
        case .veryHard: (10, 0.66, 3)
        }
    }

    /// 슬리더링크 티어 → (보드 크기, 남길 단서 비율 하한). 크기 사다리 5·6·7·8·9.
    ///
    /// 난이도의 1차 축은 **보드 크기**다 — 다섯 티어가 모두 다른 크기라 크기만으로 티어가 정해진다.
    /// 보조 노브 `clueFloorFraction`: 쉬운 티어는 단서를 더 많이 남겨(촘촘) 추론 사슬을 짧게,
    /// 어려운 티어는 더 많이 솎아 사슬을 길게 한다. 측정기를 두지 않으므로 카탈로그는 요청 티어를
    /// 그대로 스탬프하고 유일해만 강제한다(누리카베와 같은 정책).
    public static func slitherlinkSpec(_ tier: StageTier) -> (size: Int, clueFloorFraction: Double) {
        switch tier {
        case .veryEasy: (5, 0.52)
        case .easy:     (6, 0.46)
        case .medium:   (7, 0.42)
        case .hard:     (8, 0.40)
        case .veryHard: (9, 0.38)
        }
    }

    /// Easy as ABC 티어 → (보드 크기, 글자 수 K, 남길 단서 비율 하한). 크기 사다리 4·5·6·6·6.
    ///
    /// 난이도의 1차 축은 **보드 크기 + 글자 수**다(veryEasy~medium K3, hard~veryHard K4 — 사용자 확정).
    /// `clueFloorFraction`은 남길 가장자리 단서 비율 하한 — 쉬운 티어는 더 많이 남겨 촘촘하게,
    /// 어려운 티어는 더 솎아 추론 사슬을 길게 한다. 측정기를 두지 않으므로 카탈로그는 요청 티어를
    /// 그대로 스탬프하고 유일해만 강제한다(누리카베·슬리더링크와 같은 정책).
    ///
    /// ⚠️ **7×7은 배제한다.** 분포 측정 결과 7×7 K4 희소 보드의 유일해 증명이 폭발적으로 느리고
    /// (개당 평균 ~17s, 꼬리 47s) 분산이 커 오프라인 카탈로그 빌드가 비현실적이었다. 6×6 이내에서
    /// hard/veryHard를 K4 + 단서 희소도로 구분한다. (앱은 솔버를 돌리지 않으므로 인앱 성능과 무관.)
    ///
    /// 캘리브레이션 교훈(Hashi와 동일): 생성기는 **유일해가 깨지기 직전까지 단서를 탐욕 제거**한다.
    /// 따라서 `clueFloorFraction`은 "단서를 더 **남겨** 쉽게"만 작동한다(탐욕 최소치보다 어렵게는 못 만든다).
    /// 6×6 K4의 탐욕 최소치는 ~11단서(이게 가장 어려움)다. 그래서 **veryHard를 그 최소치**(낮은 floor)로,
    /// **hard는 floor를 높여 단서를 더 남겨 더 쉽게** 둔다. 난이도는 크기(4→5→6) → 글자수(K3→K4) →
    /// 단서 희소도(hard→veryHard) 순으로 오른다. 측정기는 없다 — 요청 티어를 스탬프하고 유일해만 강제한다.
    public static func easyAsABCSpec(_ tier: StageTier) -> (size: Int, letters: Int, clueFloorFraction: Double) {
        switch tier {
        case .veryEasy: (4, 3, 0.62)  // 단서 촘촘
        case .easy:     (5, 3, 0.55)
        case .medium:   (6, 3, 0.50)
        case .hard:     (6, 4, 0.60)  // K4지만 단서 많이 남겨 veryHard보다 쉽게
        case .veryHard: (6, 4, 0.42)  // K4 탐욕 최소치(~11단서) = 가장 어려움
        }
    }

    /// Star Battle 티어 → (보드 크기, 별 수 K). 크기·별 수 사다리(사용자 확정 — 1★→2★).
    ///
    /// 난이도의 1차 축은 **보드 크기 + 별 수**다: veryEasy~easy는 1★(작은 격자), medium~veryHard는
    /// 2★(큰 격자). 측정기를 두지 않으므로 카탈로그는 요청 티어를 그대로 스탬프하고 유일해만 강제한다
    /// (누리카베·슬리더링크·Easy ABC와 같은 정책). 영역 분할이 유일해를 만들지 못하면 재생성이 거른다.
    ///
    /// ⚠️ 1차안 — `rate-starbattle`/`sweep`로 생성기 분포(유일해 수율·생성 시간)를 측정해 확정한다.
    /// (Hashi 교훈: 이론 사다리 ≠ 생성기 도달 분포.)
    public static func starBattleSpec(_ tier: StageTier) -> (size: Int, stars: Int) {
        switch tier {
        case .veryEasy: (5, 1)
        case .easy:     (6, 1)
        case .medium:   (8, 2)
        case .hard:     (9, 2)
        case .veryHard: (10, 2)
        }
    }

    public static func generate(for kind: PuzzleKind) -> CatalogBuilder.Generate {
        switch kind {
        case .takuzu:
            return { tier, rng in
                let spec = takuzuSpec(tier)
                let board = TakuzuGenerator(size: spec.size, hintCandidates: spec.hints)
                    .generate(targetGivens: spec.targetGivens, maxTechnique: spec.maxTechnique, using: &rng)
                return PuzzleDefinition.make(from: board)
            }
        case .shikaku:
            return { tier, rng in
                let spec = shikakuSpec(tier)
                let board = ShikakuGenerator(size: spec.size).generate(difficulty: spec.difficulty, using: &rng)
                return PuzzleDefinition.make(from: board)
            }
        case .hashi:
            return { tier, rng in
                let spec = hashiSpec(tier)
                // difficulty 파라미터는 하시 생성기가 쓰지 않는다 — 난이도는 rate()+재생성이 강제한다.
                let board = HashiGenerator(size: spec.size, targetIslands: spec.islands)
                    .generate(difficulty: .medium, using: &rng)
                return PuzzleDefinition.make(from: board)
            }
        case .nurikabe:
            return { tier, rng in
                let spec = nurikabeSpec(tier)
                let board = NurikabeGenerator(
                    size: spec.size, seaFraction: spec.seaFraction, maxIslandSize: spec.maxIslandSize
                ).generate(difficulty: .medium, using: &rng)
                return PuzzleDefinition.make(from: board)
            }
        case .slitherlink:
            return { tier, rng in
                let spec = slitherlinkSpec(tier)
                let board = SlitherlinkGenerator(size: spec.size, clueFloorFraction: spec.clueFloorFraction)
                    .generate(difficulty: .medium, using: &rng)
                return PuzzleDefinition.make(from: board)
            }
        case .easyAsABC:
            return { tier, rng in
                let spec = easyAsABCSpec(tier)
                let board = EasyAsABCGenerator(
                    size: spec.size, letters: spec.letters, clueFloorFraction: spec.clueFloorFraction
                ).generate(difficulty: .medium, using: &rng)
                return PuzzleDefinition.make(from: board)
            }
        case .starBattle:
            return { tier, rng in
                let spec = starBattleSpec(tier)
                let board = StarBattleGenerator(size: spec.size, stars: spec.stars)
                    .generate(difficulty: .medium, using: &rng)
                return PuzzleDefinition.make(from: board)
            }
        case .hitori:
            // 생성기 미구현 — Hitori는 현재 튜토리얼(손제작)만 제공한다.
            return { _, _ in fatalError("Hitori 생성기는 아직 없습니다") }
        }
    }

    public static func verify(for kind: PuzzleKind) -> CatalogBuilder.Verify {
        switch kind {
        case .takuzu:
            return { $0.takuzuBoard().map { TakuzuSolver().hasUniqueSolution($0) } ?? false }
        case .shikaku:
            return { $0.shikakuBoard().map { ShikakuSolver().hasUniqueSolution($0) } ?? false }
        case .hashi:
            return { $0.hashiBoard().map { HashiSolver().hasUniqueSolution($0) } ?? false }
        case .nurikabe:
            return { $0.nurikabeBoard().map { NurikabeSolver().hasUniqueSolution($0) } ?? false }
        case .slitherlink:
            return { $0.slitherlinkBoard().map { SlitherlinkSolver().hasUniqueSolution($0) } ?? false }
        case .easyAsABC:
            return { $0.easyAsABCBoard().map { EasyAsABCSolver().hasUniqueSolution($0) } ?? false }
        case .starBattle:
            return { $0.starBattleBoard().map { StarBattleSolver().hasUniqueSolution($0) } ?? false }
        case .hitori:
            // 솔버 미구현 — 생성 파이프라인에 Hitori가 아직 없다.
            return { _ in false }
        }
    }

    /// 측정 티어 클로저. 측정기가 있는 종류만 제공한다 — 카탈로그가 "측정 == 요청"을
    /// 검증해 스탬프를 정직하게 만든다. 측정기가 없으면 nil(요청 티어 그대로 스탬프).
    public static func rate(for kind: PuzzleKind) -> CatalogBuilder.Rate? {
        switch kind {
        case .takuzu:
            return { definition in
                guard let board = definition.takuzuBoard(),
                      let technique = TakuzuDifficultyRater().hardestTechniqueRequired(board)
                else { return nil }
                let givens = (0..<board.size).reduce(0) { sum, r in
                    sum + (0..<board.size).reduce(0) { $0 + (board.isGiven(GridPosition(row: r, col: $1)) ? 1 : 0) }
                }
                return takuzuTier(size: board.size, givens: givens, technique: technique)
            }
        case .shikaku:
            return { definition in
                guard let board = definition.shikakuBoard(),
                      let technique = ShikakuDifficultyRater().hardestTechniqueRequired(board)
                else { return nil }
                return shikakuTier(size: board.size, technique: technique)
            }
        case .hashi:
            return { definition in
                guard let board = definition.hashiBoard(),
                      let technique = HashiDifficultyRater().hardestTechniqueRequired(board)
                else { return nil }
                return hashiTier(size: board.size, islands: board.islands.count, technique: technique)
            }
        case .nurikabe:
            // 측정기 없음 — 다섯 티어가 모두 다른 크기라 요청 티어(크기)가 곧 난이도다.
            // 카탈로그는 요청 티어를 그대로 스탬프하고 유일해만 강제한다.
            return nil
        case .slitherlink:
            // 측정기 없음 — 누리카베와 동일 정책(크기가 곧 티어, 유일해만 강제).
            return nil
        case .easyAsABC:
            // 측정기 없음 — 크기·글자 수가 곧 티어다. 카탈로그는 요청 티어를 스탬프하고 유일해만 강제한다.
            return nil
        case .starBattle:
            // 측정기 없음 — 크기·별 수가 곧 티어다. 카탈로그는 요청 티어를 스탬프하고 유일해만 강제한다.
            return nil
        case .hitori:
            // 측정기 없음(생성기도 아직 없음).
            return nil
        }
    }

    /// 종류별로 시드를 분리해 같은 챕터/스테이지라도 다른 퍼즐이 나오게 한다.
    public static func baseSeed(for kind: PuzzleKind) -> UInt64 {
        switch kind {
        case .takuzu: 1_000_000
        case .shikaku: 2_000_000
        case .hashi: 3_000_000
        case .nurikabe: 4_000_000
        case .slitherlink: 5_000_000
        case .easyAsABC: 6_000_000
        case .starBattle: 7_000_000
        case .hitori: 8_000_000
        }
    }
}
