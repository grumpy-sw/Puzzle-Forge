import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct EasyAsABCGeneratorTests {
    let solver = EasyAsABCSolver()

    @Test
    func generatedPuzzleHasUniqueSolution() {
        let generator = EasyAsABCGenerator(size: 5, letters: 3, clueFloorFraction: 0.55)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(solver.hasUniqueSolution(board), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func sameSeedProducesSamePuzzle() {
        let generator = EasyAsABCGenerator(size: 5, letters: 3, clueFloorFraction: 0.55)
        var rng1 = SeededGenerator(seed: 42)
        var rng2 = SeededGenerator(seed: 42)
        #expect(generator.generate(difficulty: .medium, using: &rng1)
                == generator.generate(difficulty: .medium, using: &rng2))
    }

    @Test
    func respectsClueFloor() {
        // 단서 솎기는 하한(floor) 아래로 내려가지 않는다 — 쉬운 티어의 "더 많이 남기기" 보장.
        let floorFraction = 0.62
        let generator = EasyAsABCGenerator(size: 4, letters: 3, clueFloorFraction: floorFraction)
        let floor = Int((floorFraction * 16).rounded(.up))
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            let clues = (board.top + board.bottom + board.left + board.right).count { $0 != nil }
            #expect(clues >= floor, "seed \(seed): 단서 \(clues) < 하한 \(floor)")
        }
    }

    @Test
    func hardTierSpecMatchesBoardShape() {
        // veryHard 스펙(6×6 K4)도 크기·글자 수가 그대로 나온다.
        let spec = StandardContent.easyAsABCSpec(.veryHard)
        let generator = EasyAsABCGenerator(
            size: spec.size, letters: spec.letters, clueFloorFraction: spec.clueFloorFraction
        )
        var rng = SeededGenerator(seed: 7)
        let board = generator.generate(difficulty: .medium, using: &rng)
        #expect(board.size == spec.size)
        #expect(board.letters == spec.letters)
        #expect(solver.hasUniqueSolution(board))
    }
}
