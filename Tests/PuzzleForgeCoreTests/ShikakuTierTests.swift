import Testing
import PuzzleKit
@testable import PuzzleForgeCore

/// 시카쿠 5티어(StageTier) 매핑과 생성 정직성 검증.
/// `ShikakuDifficultyRaterTests`(rater 자체의 3-level Difficulty)와 달리, 여기서는
/// `StandardContent`의 (크기 × 기법) → StageTier 사다리와 생성기가 그 사다리를
/// 실제로 도달하는지(곡선 강제), 그리고 1×1 조각이 절대 나오지 않는지를 본다.
struct ShikakuTierTests {
    let rater = ShikakuDifficultyRater()
    let solver = ShikakuSolver()

    // MARK: - 티어 매핑 (경계)

    @Test
    func tierMappingBoundaries() {
        typealias T = ShikakuDifficultyRater.Technique
        // 5×5: elimination까지 veryEasy, hypothesis는 nil
        #expect(StandardContent.shikakuTier(size: 5, technique: .singletons) == .veryEasy)
        #expect(StandardContent.shikakuTier(size: 5, technique: .elimination) == .veryEasy)
        #expect(StandardContent.shikakuTier(size: 5, technique: .hypothesis) == nil)
        // 6×6: singletons→easy, elimination→medium, hypothesis 금지
        #expect(StandardContent.shikakuTier(size: 6, technique: .singletons) == .easy)
        #expect(StandardContent.shikakuTier(size: 6, technique: .elimination) == .medium)
        #expect(StandardContent.shikakuTier(size: 6, technique: .hypothesis) == nil)
        // 7×7: elimination 이상만 hard (단일 후보만이면 너무 쉬움 → nil)
        #expect(StandardContent.shikakuTier(size: 7, technique: .singletons) == nil)
        #expect(StandardContent.shikakuTier(size: 7, technique: .elimination) == .hard)
        #expect(StandardContent.shikakuTier(size: 7, technique: .hypothesis) == .hard)
        // 8×8: 항상 veryHard
        #expect(StandardContent.shikakuTier(size: 8, technique: .singletons) == .veryHard)
        #expect(StandardContent.shikakuTier(size: 8, technique: .hypothesis) == .veryHard)
        _ = T.singletons
    }

    // MARK: - 스펙 크기 사다리

    @Test
    func specSizeLadder() {
        #expect(StandardContent.shikakuSpec(.veryEasy).size == 5)
        #expect(StandardContent.shikakuSpec(.easy).size == 6)
        #expect(StandardContent.shikakuSpec(.medium).size == 6)
        #expect(StandardContent.shikakuSpec(.hard).size == 7)
        #expect(StandardContent.shikakuSpec(.veryHard).size == 8)
    }

    // MARK: - 1×1 조각 금지

    /// 보드뷰가 1칸 직사각형을 그릴 수 없으므로, 어떤 티어/시드에서도 넓이 1 단서가 나오면 안 된다.
    @Test
    func noUnitCluesAcrossTiers() {
        let generate = StandardContent.generate(for: .shikaku)
        for tier in StageTier.allCases {
            for seed in UInt64(1)...20 {
                var rng = SeededGenerator(seed: 9_100_000 &+ seed)
                guard let board = generate(tier, &rng).shikakuBoard() else { continue }
                #expect(!board.clues.contains { $0.area == 1 },
                        "\(tier) seed \(seed): 넓이 1 단서가 생성됨")
            }
        }
    }

    // MARK: - 곡선 도달성 (정직성)

    /// 각 티어는 합리적 표본 안에서 "측정 == 요청"이 적어도 한 번은 성립해야 한다.
    /// (카탈로그 빌더가 그 일치를 재시도로 강제하므로, 도달 불가하면 카탈로그가 무한정 헛돈다.)
    @Test
    func everyTierIsReachable() {
        let generate = StandardContent.generate(for: .shikaku)
        for tier in StageTier.allCases {
            var matches = 0
            for seed in UInt64(0)..<40 {
                var rng = SeededGenerator(seed: 9_200_000 &+ seed)
                guard let board = generate(tier, &rng).shikakuBoard(),
                      solver.hasUniqueSolution(board),
                      let technique = rater.hardestTechniqueRequired(board)
                else { continue }
                if StandardContent.shikakuTier(size: board.size, technique: technique) == tier {
                    matches += 1
                }
            }
            #expect(matches > 0, "\(tier): 40 시드 안에 측정==요청 보드가 하나도 없음")
        }
    }
}
