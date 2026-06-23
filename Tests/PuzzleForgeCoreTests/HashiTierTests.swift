import Testing
import PuzzleKit
@testable import PuzzleForgeCore

/// 하시 5티어(StageTier) 매핑과 생성 정직성 검증.
/// `HashiDifficultyRaterTests`(rater 자체)와 달리, 여기서는 `StandardContent`의
/// (크기 × 섬밀도 × 기법) → StageTier 사다리와 생성기가 그 사다리를 실제로 도달하는지(곡선 강제)를 본다.
///
/// 캘리브레이션 메모: 이 생성기·측정기 조합은 degree·hypothesis 두 기법만 실효적으로 도달한다
/// (connectivity는 분포 0). 그래서 난이도 1차 축은 보드 크기·섬 밀도이고 최상위만 가정법이다.
struct HashiTierTests {
    let rater = HashiDifficultyRater()
    let solver = HashiSolver()

    // MARK: - 티어 매핑 (경계)

    @Test
    func tierMappingBoundaries() {
        // 5×5: 가정법 없이 풀려야 veryEasy, 가정법이면 nil
        #expect(StandardContent.hashiTier(size: 5, islands: 5, technique: .degree) == .veryEasy)
        #expect(StandardContent.hashiTier(size: 5, islands: 5, technique: .connectivity) == .veryEasy)
        #expect(StandardContent.hashiTier(size: 5, islands: 5, technique: .hypothesis) == nil)
        // 7×7: 섬 밀도로 easy/medium, 가정법은 금지(nil)
        #expect(StandardContent.hashiTier(size: 7, islands: 7, technique: .degree) == .easy)
        #expect(StandardContent.hashiTier(size: 7, islands: 8, technique: .degree) == .easy)
        #expect(StandardContent.hashiTier(size: 7, islands: 9, technique: .degree) == .medium)
        #expect(StandardContent.hashiTier(size: 7, islands: 10, technique: .degree) == .medium)
        #expect(StandardContent.hashiTier(size: 7, islands: 10, technique: .hypothesis) == nil)
        // 9×9: 비-가정법=hard, 가정법=veryHard
        #expect(StandardContent.hashiTier(size: 9, islands: 10, technique: .degree) == .hard)
        #expect(StandardContent.hashiTier(size: 9, islands: 12, technique: .hypothesis) == .veryHard)
        // 사다리에 없는 크기는 nil
        #expect(StandardContent.hashiTier(size: 6, islands: 8, technique: .degree) == nil)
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
                      solver.hasUniqueSolution(board),
                      let technique = rater.hardestTechniqueRequired(board)
                else { continue }
                if StandardContent.hashiTier(size: board.size, islands: board.islands.count, technique: technique) == tier {
                    matches += 1
                }
            }
            #expect(matches > 0, "\(tier): 60 시드 안에 측정==요청 보드가 하나도 없음")
        }
    }
}
