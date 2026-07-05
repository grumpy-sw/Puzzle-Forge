import Testing
import PuzzleKit

struct HitoriSolverTests {
    let solver = HitoriSolver()

    /// 손제작 튜토리얼 보드는 유일해다 (정답: (1,1)(1,3)(2,0)(2,4)(3,2)(4,1)(4,4) 칠하기).
    @Test
    func sampleHasUniqueSolution() {
        #expect(solver.hasUniqueSolution(HitoriPuzzles.sample))
    }

    /// 이미 놓인 마크는 고정 제약이다 — 정답에서 칠해야 하는 칸을 흰 칸(circle)으로
    /// 확정하면 해가 없다.
    @Test
    func fixedCircleOnMustShadeCellKillsAllSolutions() {
        var board = HitoriPuzzles.sample
        board[GridPosition(row: 1, col: 1)] = .circle
        #expect(solver.solutionCount(board, limit: 2) == 0)
    }

    /// 정답 칠하기를 미리 놓으면 해는 정확히 그 하나다.
    @Test
    func fixedAnswerMarksYieldExactlyOneSolution() {
        var board = HitoriPuzzles.sample
        for (r, c) in [(1, 1), (1, 3), (2, 0), (2, 4), (3, 2), (4, 1), (4, 4)] {
            board[GridPosition(row: r, col: c)] = .shaded
        }
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }

    /// 중복이 전혀 없는 보드(라틴 사각형)는 유일해가 아니다 — "아무것도 안 칠함"과
    /// "모서리 한 칸 칠함"이 모두 유효한 해다(칠하기 규칙상 중복 없는 칸도 칠할 수 있다).
    @Test
    func latinSquareBoardIsNotUnique() {
        let board = HitoriBoard(size: 3, numbers: [
            [1, 2, 3],
            [2, 3, 1],
            [3, 1, 2],
        ])
        #expect(solver.solutionCount(board, limit: 3) >= 2)
    }

    /// 한 행이 같은 숫자로만 채워진 극단 보드 — 흰 칸은 행에 하나만 남아야 하는데
    /// 칠한 칸은 비인접이어야 하므로 3연속 같은 숫자는 해가 없다… 대신 여기선
    /// "해 개수 셈이 규칙 3(연결성)을 지키는지"를 본다: 칠하기가 흰 칸을 끊으면 해가 아니다.
    @Test
    func disconnectionIsRejected() {
        // 2×2, 대각선 두 칸을 칠해야만 중복이 풀리는 보드: [1,1],[1,1].
        // 어떤 칠하기든 (비인접 조건상 대각 2칸) 흰 칸 2개가 대각으로 남아 끊긴다 → 해 0.
        let board = HitoriBoard(size: 2, numbers: [
            [1, 1],
            [1, 1],
        ])
        #expect(solver.solutionCount(board, limit: 2) == 0)
    }
}
