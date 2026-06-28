import Testing
import PuzzleKit
@testable import PuzzleForgeCore

/// 하시 5티어(StageTier) 매핑과 생성 정직성 검증.
/// `HashiDifficultyRaterTests`(rater 자체)와 달리, 여기서는 `StandardContent`의
/// (크기 × 섬밀도) → StageTier 사다리와 생성기가 그 사다리를 실제로 도달하는지(곡선 강제)를 본다.
///
/// 캘리브레이션 메모: 추론 기법 축은 분류에 쓰지 않는다(connectivity 분포 0, hypothesis는 어느
/// 밀도에서나 소수). 난이도 곡선은 **보드 크기 + 섬 밀도** 2축이며, 분류는 순수 기하다(솔버 없음).
struct HashiTierTests {
    let solver = HashiSolver()

    // MARK: - 티어 매핑 (경계)

    @Test
    func tierMappingBoundaries() {
        // 5×5 → veryEasy
        #expect(StandardContent.hashiTier(size: 5, islands: 5) == .veryEasy)
        // 7×7: 섬 밀도로 easy(≤8)/medium(≥9)
        #expect(StandardContent.hashiTier(size: 7, islands: 7) == .easy)
        #expect(StandardContent.hashiTier(size: 7, islands: 8) == .easy)
        #expect(StandardContent.hashiTier(size: 7, islands: 9) == .medium)
        #expect(StandardContent.hashiTier(size: 7, islands: 10) == .medium)
        // 9×9: 섬 밀도로 hard(≤10)/veryHard(≥11)
        #expect(StandardContent.hashiTier(size: 9, islands: 10) == .hard)
        #expect(StandardContent.hashiTier(size: 9, islands: 11) == .veryHard)
        #expect(StandardContent.hashiTier(size: 9, islands: 12) == .veryHard)
        // 사다리에 없는 크기는 nil
        #expect(StandardContent.hashiTier(size: 6, islands: 8) == nil)
    }

    // MARK: - 스펙 크기 사다리

    @Test
    func specSizeLadder() {
        #expect(StandardContent.hashiSpec(.veryEasy).size == 5)
        #expect(StandardContent.hashiSpec(.easy).size == 7)
        #expect(StandardContent.hashiSpec(.medium).size == 7)
        #expect(StandardContent.hashiSpec(.hard).size == 9)
        #expect(StandardContent.hashiSpec(.veryHard).size == 9)
        // 같은 크기 안에서는 섬 밀도가 올라간다
        #expect(StandardContent.hashiSpec(.easy).islands < StandardContent.hashiSpec(.medium).islands)
    }

    // MARK: - 곡선 도달성 (정직성)

    /// 각 티어는 합리적 표본 안에서 "측정 == 요청"이 적어도 한 번은 성립해야 한다.
    /// (카탈로그 빌더가 그 일치를 재시도로 강제하므로, 도달 불가하면 카탈로그가 무한정 헛돈다.)
    @Test
    func everyTierIsReachable() {
        let generate = StandardContent.generate(for: .hashi)
        for tier in StageTier.allCases {
            var matches = 0
            for seed in UInt64(0)..<60 {
                var rng = SeededGenerator(seed: 12_000_000 &+ seed)
                guard let board = generate(tier, &rng).hashiBoard(),
                      solver.hasUniqueSolution(board)
                else { continue }
                if StandardContent.hashiTier(size: board.size, islands: board.islands.count) == tier {
                    matches += 1
                }
            }
            #expect(matches > 0, "\(tier): 60 시드 안에 측정==요청 보드가 하나도 없음")
        }
    }
}
