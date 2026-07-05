import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct HitoriGeneratorTests {
    let solver = HitoriSolver()

    @Test
    func generatedPuzzleHasUniqueSolution() {
        let generator = HitoriGenerator(size: 6, shadedFraction: 0.24)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(board.size == 6, "seed \(seed) 크기 이상")
            #expect(solver.hasUniqueSolution(board), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func sameSeedProducesSamePuzzle() {
        let generator = HitoriGenerator(size: 6, shadedFraction: 0.24)
        var rng1 = SeededGenerator(seed: 42)
        var rng2 = SeededGenerator(seed: 42)
        let a = generator.generate(difficulty: .medium, using: &rng1)
        let b = generator.generate(difficulty: .medium, using: &rng2)
        #expect(a.numbers == b.numbers)
    }

    @Test
    func numbersStayInRange() {
        let generator = HitoriGenerator(size: 8, shadedFraction: 0.24)
        for seed in UInt64(1)...5 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(board.numbers.allSatisfy { row in row.allSatisfy { (1...8).contains($0) } },
                    "seed \(seed) 숫자 범위 이탈")
        }
    }

    @Test
    func tierClassifierIsInverseOfSpec() {
        for tier in StageTier.allCases {
            let size = StandardContent.hitoriSpec(tier).size
            #expect(StandardContent.hitoriTier(size: size) == tier)
        }
    }

    /// 티어 스펙의 크기 사다리(사용자 확정): 4·5·6·7·8.
    @Test
    func tierSizesMatchConfirmedLadder() {
        #expect(StandardContent.hitoriSpec(.veryEasy).size == 4)
        #expect(StandardContent.hitoriSpec(.easy).size == 5)
        #expect(StandardContent.hitoriSpec(.medium).size == 6)
        #expect(StandardContent.hitoriSpec(.hard).size == 7)
        #expect(StandardContent.hitoriSpec(.veryHard).size == 8)
    }
}
