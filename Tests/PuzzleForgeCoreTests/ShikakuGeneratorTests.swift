import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct ShikakuGeneratorTests {
    let solver = ShikakuSolver()

    @Test
    func generatedPuzzleHasUniqueSolution() {
        let generator = ShikakuGenerator(size: 6)
        for seed in UInt64(1)...15 {
            var rng = SeededGenerator(seed: seed)
            let puzzle = generator.generate(difficulty: .medium, using: &rng)
            #expect(solver.hasUniqueSolution(puzzle), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func sameSeedProducesSamePuzzle() {
        let generator = ShikakuGenerator(size: 6)
        var rng1 = SeededGenerator(seed: 42)
        var rng2 = SeededGenerator(seed: 42)
        #expect(generator.generate(difficulty: .medium, using: &rng1)
                == generator.generate(difficulty: .medium, using: &rng2))
    }

    @Test
    func cluesCoverWholeBoardArea() {
        let generator = ShikakuGenerator(size: 6)
        var rng = SeededGenerator(seed: 3)
        let puzzle = generator.generate(difficulty: .medium, using: &rng)
        let totalArea = puzzle.clues.reduce(0) { $0 + $1.area }
        #expect(totalArea == 6 * 6)
    }

    @Test
    func allDifficultiesProduceUniquePuzzles() {
        let generator = ShikakuGenerator(size: 6)
        for difficulty in Difficulty.allCases {
            var rng = SeededGenerator(seed: 50)
            let puzzle = generator.generate(difficulty: difficulty, using: &rng)
            #expect(solver.hasUniqueSolution(puzzle))
        }
    }
}
