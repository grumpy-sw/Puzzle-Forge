import Testing
import PuzzleKit

struct HitoriEngineTests {
    let engine = HitoriEngine()

    /// 샘플의 정답(칠할 칸)을 칠하면 완료로 판정한다.
    private static let solution = [(1, 1), (1, 3), (2, 0), (2, 4), (3, 2), (4, 1), (4, 4)]

    private func solvedSample() -> HitoriBoard {
        var board = HitoriPuzzles.sample
        for pos in Self.solution {
            board[GridPosition(row: pos.0, col: pos.1)] = .shaded
        }
        return board
    }

    @Test
    func solvedSampleIsComplete() {
        #expect(engine.isComplete(solvedSample()))
    }

    /// 손대지 않은 보드는 (흰 칸 숫자가 겹쳐) 미완성.
    @Test
    func untouchedBoardIsNotComplete() {
        #expect(!engine.isComplete(HitoriPuzzles.sample))
    }

    /// 동그라미(남길 칸 메모)는 완료 판정상 흰 칸과 동일 — 정답에 동그라미를 섞어도 완료다.
    @Test
    func circleCountsAsWhite() {
        var board = solvedSample()
        // 흰 칸 하나를 동그라미로.
        board[GridPosition(row: 0, col: 0)] = .circle
        #expect(engine.isComplete(board))
    }

    /// 탭은 흰 칸 → 칠하기 → 동그라미 → 흰 칸으로 순환한다.
    @Test
    func toggleCyclesMarks() {
        let pos = GridPosition(row: 0, col: 0)
        var board = HitoriPuzzles.sample
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .shaded)
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .circle)
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .normal)
    }

    /// 보드 밖 좌표 토글은 보드를 그대로 둔다.
    @Test
    func toggleOutOfBoundsIsIgnored() {
        let board = HitoriPuzzles.sample
        let after = engine.apply(.toggle(GridPosition(row: 9, col: 9)), to: board)
        #expect(after == board)
    }

    /// 가로·세로로 맞붙은 두 칠한 칸은 둘 다 충돌로 표시된다.
    @Test
    func adjacentShadedConflict() {
        var board = HitoriPuzzles.sample
        let a = GridPosition(row: 0, col: 0)
        let b = GridPosition(row: 0, col: 1)  // 가로 인접
        board[a] = .shaded
        board[b] = .shaded
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts.contains(a))
        #expect(conflicts.contains(b))
    }

    /// 손대지 않은 보드는 (중복 숫자가 가득해도) 충돌이 하나도 없다 — 히토리는 처음부터 중복이
    /// 정상이라 빨강으로 지적하지 않는다. 시작하자마자 보드가 빨개지는 부정적 첫인상을 막는다.
    @Test
    func untouchedBoardHasNoConflicts() {
        #expect(engine.conflictPositions(in: HitoriPuzzles.sample).isEmpty)
    }

    /// 연결성만 위반해도 미완성. 숫자가 모두 달라 중복이 없고, 칠한 칸끼리도 (대각이라) 인접하지
    /// 않지만, 칠하기가 한 흰 칸을 고립시키면 완료가 아니어야 한다.
    @Test
    func disconnectedWhiteCellsAreNotComplete() {
        var board = HitoriBoard(size: 3, numbers: [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9],
        ])
        // (0,0)의 두 이웃 (0,1)·(1,0)을 칠하면 (0,0)이 나머지 흰 칸과 끊긴다.
        board[GridPosition(row: 0, col: 1)] = .shaded  // (1,0)과는 대각이라 비인접
        board[GridPosition(row: 1, col: 0)] = .shaded
        #expect(!engine.isComplete(board))
    }
}
