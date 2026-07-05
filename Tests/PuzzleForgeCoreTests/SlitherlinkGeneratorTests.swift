import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct SlitherlinkGeneratorTests {
    let solver = SlitherlinkSolver()

    @Test
    func generatedPuzzleHasUniqueSolution() {
        let generator = SlitherlinkGenerator(size: 6, clueFloorFraction: 0.46)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(board.size == 6, "seed \(seed) 크기 이상")
            #expect(solver.hasUniqueSolution(board), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func sameSeedProducesSamePuzzle() {
        let generator = SlitherlinkGenerator(size: 6, clueFloorFraction: 0.46)
        var rng1 = SeededGenerator(seed: 42)
        var rng2 = SeededGenerator(seed: 42)
        #expect(generator.generate(difficulty: .medium, using: &rng1)
                == generator.generate(difficulty: .medium, using: &rng2))
    }

    @Test
    func respectsClueFloor() {
        // 단서 솎기는 하한(floor) 아래로 내려가지 않는다 — 쉬운 티어의 "더 많이 남기기" 보장.
        let floorFraction = 0.52
        let generator = SlitherlinkGenerator(size: 5, clueFloorFraction: floorFraction)
        let floor = Int((floorFraction * 25).rounded(.up))
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(board.clues.count >= floor, "seed \(seed): 단서 \(board.clues.count) < 하한 \(floor)")
        }
    }

    @Test
    func tierClassifierIsInverseOfSpec() {
        for tier in StageTier.allCases {
            let size = StandardContent.slitherlinkSpec(tier).size
            #expect(StandardContent.slitherlinkTier(size: size) == tier)
        }
    }
}
