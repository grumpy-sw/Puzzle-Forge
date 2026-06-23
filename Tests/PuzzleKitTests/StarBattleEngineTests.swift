import Testing
import PuzzleKit

struct StarBattleEngineTests {
    let engine = StarBattleEngine()

    /// 샘플의 정답 별 배치를 놓으면 완료로 판정한다.
    @Test
    func solvedSampleIsComplete() {
        var board = StarBattlePuzzles.sample
        for pos in [(0, 0), (1, 2), (2, 4), (3, 1), (4, 3)] {
            board[GridPosition(row: pos.0, col: pos.1)] = .star
        }
        #expect(engine.isComplete(board))
    }

    /// 빈 보드는 미완성.
    @Test
    func emptyBoardIsNotComplete() {
        #expect(!engine.isComplete(StarBattlePuzzles.sample))
    }

    /// 배제점(dot)은 완료 판정에 영향을 주지 않는다.
    @Test
    func dotsDoNotAffectCompletion() {
        var board = StarBattlePuzzles.sample
        for pos in [(0, 0), (1, 2), (2, 4), (3, 1), (4, 3)] {
            board[GridPosition(row: pos.0, col: pos.1)] = .star
        }
        // 빈 칸 하나를 배제점으로.
        board[GridPosition(row: 0, col: 1)] = .dot
        #expect(engine.isComplete(board))
    }

    /// 탭은 빈칸 → 별 → 배제점 → 빈칸으로 순환한다.
    @Test
    func toggleCyclesMarks() {
        let pos = GridPosition(row: 0, col: 0)
        var board = StarBattlePuzzles.sample
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .star)
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .dot)
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .empty)
    }

    /// 보드 밖 좌표 토글은 보드를 그대로 둔다.
    @Test
    func toggleOutOfBoundsIsIgnored() {
        let board = StarBattlePuzzles.sample
        let after = engine.apply(.toggle(GridPosition(row: 9, col: 9)), to: board)
        #expect(after == board)
    }

    /// 8방향으로 맞붙은 두 별은 둘 다 충돌로 표시된다.
    @Test
    func adjacentStarsConflict() {
        var board = StarBattlePuzzles.sample
        let a = GridPosition(row: 0, col: 0)
        let b = GridPosition(row: 1, col: 1)  // 대각 인접
        board[a] = .star
        board[b] = .star
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts.contains(a))
        #expect(conflicts.contains(b))
    }
}
