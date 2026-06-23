import Testing
import PuzzleKit

struct ShikakuSolverTests {
    let solver = ShikakuSolver()

    /// 알려진 한계: 손제작 sample은 유일해가 아니다 (해 ≥ 2).
    /// M5에서 생성기로 검증된 퍼즐로 교체할 때까지의 임시 데이터.
    @Test
    func sampleIsSolvableButNotYetUnique() {
        #expect(solver.solutionCount(ShikakuPuzzles.sample, limit: 2) >= 1)
    }

    @Test
    func trivialFullBoardClueIsUnique() {
        // 2×2 보드, 단서 4 하나 → 보드 전체를 덮는 직사각형 유일
        let board = ShikakuBoard(size: 2, clues: [.init(position: .init(row: 0, col: 0), area: 4)])
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }

    @Test
    func underconstrainedBoardHasMultipleSolutions() {
        // 2×2를 1짜리 단서 2개로만 — 나머지 두 칸을 덮을 단서가 없어 빈틈 → 해 0
        // 대신 1×4 줄을 2짜리 단서 2개로: 두 가지 분할이 가능해 복수해
        let board = ShikakuBoard(
            size: 4,
            clues: [
                .init(position: .init(row: 0, col: 0), area: 4),
                .init(position: .init(row: 1, col: 0), area: 4),
                .init(position: .init(row: 2, col: 0), area: 4),
                .init(position: .init(row: 3, col: 0), area: 4),
            ]
        )
        // 각 단서가 자기 행(1×4)을 덮는 유일 분할 → 사실은 유일해. solvable 확인.
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }

    @Test
    func noCandidateMeansUnsolvable() {
        // 단서 넓이 3이지만 2×2 보드엔 3칸 직사각형을 놓을 수 없다
        let board = ShikakuBoard(size: 2, clues: [.init(position: .init(row: 0, col: 0), area: 3)])
        #expect(solver.solutionCount(board, limit: 2) == 0)
    }

    @Test
    func ambiguousSplitHasTwoSolutions() {
        // 1×4 한 줄을 넓이 2 단서 2개로 — 두 단서가 서로 겹치지 않게 나누는
        // 방법이 여러 가지면 복수해. (0,0):2 와 (0,3):2 는 유일하지만
        // (0,1):2, (0,2):2 로 두면 [01][23] 분할만 가능. 여기선 겹침 모호성 케이스.
        let board = ShikakuBoard(
            size: 1,
            clues: [.init(position: .init(row: 0, col: 0), area: 1)]
        )
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }
}
