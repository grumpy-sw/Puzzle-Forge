import Testing
import PuzzleKit

@Suite("SlitherlinkSolver")
struct SlitherlinkSolverTests {
    let solver = SlitherlinkSolver()

    @Test func sampleIsUnique() {
        #expect(solver.solutionCount(SlitherlinkPuzzles.sample, limit: 2) == 1)
    }

    @Test func singleCellFullLoopIsUnique() {
        // 1×1, clue (0,0)=4 → 유일한 고리(네 변)
        let board = SlitherlinkBoard(size: 1, clues: [.init(position: .init(row: 0, col: 0), count: 4)])
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }

    @Test func zeroClueHasNoLoop() {
        // 1×1, clue=0 → 선이 없어야 하므로 고리가 없다 → 해 0
        let board = SlitherlinkBoard(size: 1, clues: [.init(position: .init(row: 0, col: 0), count: 0)])
        #expect(solver.solutionCount(board, limit: 2) == 0)
    }

    @Test func impossibleClueHasNoSolution() {
        // 1×1, clue=4 인접 칸 없이도 가능하지만, clue=4 + 인접 강제로 모순 만들기:
        // 2×1은 불가하니, 모서리 칸 clue=4를 두 칸이 공유해 충돌시키는 대신 단순 불가 케이스:
        // size 1, clue=3 은 닫힌 고리(차수 0/2)와 양립 불가 → 해 0
        let board = SlitherlinkBoard(size: 1, clues: [.init(position: .init(row: 0, col: 0), count: 3)])
        #expect(solver.solutionCount(board, limit: 2) == 0)
    }

    @Test func unclued2x2HasMultipleLoops() {
        // 단서 없는 2×2 → 여러 단일 고리(전체 테두리, 각 1칸 고리 등) → limit에서 멈춤
        let board = SlitherlinkBoard(size: 2, clues: [])
        #expect(solver.solutionCount(board, limit: 2) == 2)
    }

    @Test func allTwosRingIsUnique() {
        // 2×2 모든 칸 clue=2 → 유일한 해는 바깥 테두리 고리
        let board = SlitherlinkBoard(size: 2, clues: [
            .init(position: .init(row: 0, col: 0), count: 2),
            .init(position: .init(row: 0, col: 1), count: 2),
            .init(position: .init(row: 1, col: 0), count: 2),
            .init(position: .init(row: 1, col: 1), count: 2),
        ])
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }

    @Test func roundTripDefinitionPreservesUniqueness() {
        let def = PuzzleDefinition.make(from: SlitherlinkPuzzles.sample)
        let restored = def.slitherlinkBoard()
        #expect(restored == SlitherlinkPuzzles.sample)
        #expect(solver.solutionCount(restored!, limit: 2) == 1)
    }
}
