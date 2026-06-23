import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct HashiGeneratorTests {
    let solver = HashiSolver()

    @Test
    func generatedPuzzleHasUniqueSolution() {
        let generator = HashiGenerator(size: 7, targetIslands: 7)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let puzzle = generator.generate(difficulty: .medium, using: &rng)
            #expect(solver.hasUniqueSolution(puzzle), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func sameSeedProducesSamePuzzle() {
        let generator = HashiGenerator(size: 7, targetIslands: 7)
        var rng1 = SeededGenerator(seed: 42)
        var rng2 = SeededGenerator(seed: 42)
        #expect(generator.generate(difficulty: .medium, using: &rng1)
                == generator.generate(difficulty: .medium, using: &rng2))
    }

    @Test
    func everyIslandRequiresAtLeastOneBridge() {
        let generator = HashiGenerator(size: 7, targetIslands: 7)
        var rng = SeededGenerator(seed: 5)
        let puzzle = generator.generate(difficulty: .medium, using: &rng)
        #expect(puzzle.islands.allSatisfy { $0.required >= 1 && $0.required <= 8 })
    }
}
