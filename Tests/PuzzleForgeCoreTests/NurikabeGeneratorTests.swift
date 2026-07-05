import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct NurikabeGeneratorTests {
    let solver = NurikabeSolver()

    @Test
    func generatedPuzzleHasUniqueSolution() {
        // medium 스펙(8×8, 바다 0.68, 섬 ≤4) — 캘리브레이션 고원이라 유일해가 안정적으로 나온다.
        let generator = NurikabeGenerator(size: 8, seaFraction: 0.68, maxIslandSize: 4)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(board.size == 8, "seed \(seed) 크기 이상")
            #expect(solver.hasUniqueSolution(board), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func sameSeedProducesSamePuzzle() {
        let generator = NurikabeGenerator(size: 8, seaFraction: 0.68, maxIslandSize: 4)
        var rng1 = SeededGenerator(seed: 42)
        var rng2 = SeededGenerator(seed: 42)
        #expect(generator.generate(difficulty: .medium, using: &rng1)
                == generator.generate(difficulty: .medium, using: &rng2))
    }

    @Test
    func respectsMaxIslandSize() {
        // 단서 숫자(=섬 크기)는 maxIslandSize를 넘지 않는다.
        let generator = NurikabeGenerator(size: 10, seaFraction: 0.68, maxIslandSize: 5)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(board.clues.allSatisfy { $0.count <= 5 }, "seed \(seed) 섬 크기 초과")
        }
    }

    @Test
    func clueCountsSumWithSeaFractionRoughly() {
        // 단서 합 = 섬 칸 수 = 전체 − 바다. 바다 성장은 목표보다 일찍 멈출 수 있으므로
        // "섬 칸 수 ≤ 전체 − 목표 바다"만 보장된다(바다 ≥ 목표).
        let generator = NurikabeGenerator(size: 8, seaFraction: 0.68, maxIslandSize: 4)
        var rng = SeededGenerator(seed: 7)
        let board = generator.generate(difficulty: .medium, using: &rng)
        let islandCells = board.clues.reduce(0) { $0 + $1.count }
        #expect(islandCells <= 64 - Int(0.68 * 64))
    }
}
