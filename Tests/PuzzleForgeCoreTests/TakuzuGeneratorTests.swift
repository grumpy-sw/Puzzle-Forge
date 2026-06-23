import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct TakuzuGeneratorTests {
    let solver = TakuzuSolver()

    @Test
    func generatedPuzzleHasUniqueSolution() {
        let generator = TakuzuGenerator(size: 6)
        for seed in UInt64(1)...20 {
            var rng = SeededGenerator(seed: seed)
            let puzzle = generator.generate(difficulty: .medium, using: &rng)
            #expect(solver.hasUniqueSolution(puzzle), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func sameSeedProducesSamePuzzle() {
        let generator = TakuzuGenerator(size: 6)
        var rng1 = SeededGenerator(seed: 42)
        var rng2 = SeededGenerator(seed: 42)
        let a = generator.generate(difficulty: .medium, using: &rng1)
        let b = generator.generate(difficulty: .medium, using: &rng2)
        #expect(a == b)
    }

    @Test
    func easierDifficultyHasMoreGivens() {
        let generator = TakuzuGenerator(size: 6)
        func givenCount(_ difficulty: Difficulty, seed: UInt64) -> Int {
            var rng = SeededGenerator(seed: seed)
            let puzzle = generator.generate(difficulty: difficulty, using: &rng)
            return puzzle.givenMask.flatMap { $0 }.count { $0 }
        }
        // 같은 시드에서 easy가 hard보다 단서가 많아야 한다
        #expect(givenCount(.easy, seed: 7) >= givenCount(.hard, seed: 7))
    }

    @Test
    func generatedPuzzlesCarryHints() {
        // 혼합 모드: 생성된 퍼즐엔 =/× 힌트가 들어가야 한다 (양 끝이 다 단서라 정리된 경우만 빈다).
        let generator = TakuzuGenerator(size: 6)
        var withHints = 0
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let puzzle = generator.generate(difficulty: .medium, using: &rng)
            if !puzzle.constraints.isEmpty { withHints += 1 }
        }
        #expect(withHints >= 8, "대부분의 퍼즐이 힌트를 가져야 한다 (실제 \(withHints)/10)")
    }

    @Test
    func respectsTargetGivensAndTechniqueCeiling() {
        // 난이도 모델: 고정 칸 수가 목표 이상이고, 추론 천장을 넘지 않아야 한다(추측 강요 금지).
        let generator = TakuzuGenerator(size: 6)
        let rater = TakuzuDifficultyRater()
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let puzzle = generator.generate(targetGivens: 16, maxTechnique: .lineEnumeration, using: &rng)
            let givens = puzzle.givenMask.flatMap { $0 }.count { $0 }
            #expect(givens >= 16, "seed \(seed): 고정 칸 \(givens) < 목표 16")
            #expect(solver.hasUniqueSolution(puzzle), "seed \(seed) 유일해 실패")
            let technique = rater.hardestTechniqueRequired(puzzle)
            #expect(technique != nil && technique! <= .lineEnumeration,
                    "seed \(seed): 천장 초과(\(String(describing: technique))) — 추측 강요")
        }
    }

    @Test
    func allDifficultiesProduceUniquePuzzles() {
        let generator = TakuzuGenerator(size: 6)
        for difficulty in Difficulty.allCases {
            var rng = SeededGenerator(seed: 100)
            let puzzle = generator.generate(difficulty: difficulty, using: &rng)
            #expect(solver.hasUniqueSolution(puzzle))
        }
    }
}
