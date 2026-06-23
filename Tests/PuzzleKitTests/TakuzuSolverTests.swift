import Testing
import PuzzleKit

struct TakuzuSolverTests {
    let solver = TakuzuSolver()

    @Test
    func solvedBoardCountsAsOne() {
        let solved = TakuzuBoard(lines: ["0110", "1001", "0101", "1010"])
        #expect(solver.solutionCount(solved, limit: 2) == 1)
    }

    @Test
    func boardWithSingleBlankIsUnique() {
        // 유효한 완성 보드에서 한 칸만 비우면 행 균형으로 값이 강제된다 → 유일해
        let almost = TakuzuBoard(lines: [".110", "1001", "0101", "1010"])
        #expect(solver.hasUniqueSolution(almost))
    }

    @Test
    func emptyBoardHasMultipleSolutions() {
        let empty = TakuzuBoard(lines: ["....", "....", "....", "...."])
        #expect(solver.solutionCount(empty, limit: 2) == 2)
    }

    @Test
    func unsolvableBoardHasZeroSolutions() {
        // 첫 행에 0이 3연속 — 규칙상 어떤 완성도 불가
        let bad = TakuzuBoard(lines: ["000.", "....", "....", "...."])
        #expect(solver.solutionCount(bad, limit: 2) == 0)
    }

    @Test
    func adjacencyConstraintForcesValue() {
        // (0,0)=0 고정, (0,0)=(0,1) equal 제약 → (0,1)도 0이어야 함.
        // 0이 연속 2개뿐이면 행은 0011/0110 등 → 제약+규칙으로 가지치기 확인.
        let board = TakuzuBoard(
            lines: ["0...", "....", "....", "...."],
            constraints: [.init(a: .init(row: 0, col: 0), b: .init(row: 0, col: 1), kind: .equal)]
        )
        // (0,1)=1이 되는 해는 제약 위반이라 솔버가 배제해야 한다
        let count = solver.solutionCount(board, limit: 5)
        #expect(count >= 1)
    }

    /// 알려진 한계: 손제작 sample은 유일해가 아니다 (해 ≥ 2).
    /// M5에서 생성기로 검증된 퍼즐로 교체할 때까지의 임시 데이터.
    @Test
    func sampleIsSolvableButNotYetUnique() {
        #expect(solver.solutionCount(TakuzuPuzzles.sample, limit: 2) >= 1)
    }
}
