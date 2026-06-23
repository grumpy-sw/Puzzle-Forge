import Testing
import PuzzleKit

struct EasyAsABCEngineTests {
    let engine = EasyAsABCEngine()

    /// 정답 보드: 4×4, 글자 3종.
    ///   A B C .
    ///   B C . A
    ///   C . A B
    ///   . A B C
    private func solvedSample() -> EasyAsABCBoard {
        var board = EasyAsABCPuzzles.sample
        let solution: [[Int?]] = [
            [0, 1, 2, nil],
            [1, 2, nil, 0],
            [2, nil, 0, 1],
            [nil, 0, 1, 2],
        ]
        for r in 0..<4 {
            for c in 0..<4 {
                board[GridPosition(row: r, col: c)] = solution[r][c].map { .letter($0) } ?? .empty
            }
        }
        return board
    }

    // MARK: - apply

    @Test
    func placeAndEraseLetter() {
        var board = EasyAsABCPuzzles.sample
        let pos = GridPosition(row: 1, col: 1)
        board = engine.apply(.place(pos, letter: 2), to: board)
        #expect(board.letter(at: pos) == 2)
        board = engine.apply(.place(pos, letter: nil), to: board)
        #expect(board.letter(at: pos) == nil)
    }

    @Test
    func outOfRangeLetterIsIgnored() {
        let board = EasyAsABCPuzzles.sample  // letters = 3 → 유효 글자 0,1,2
        let after = engine.apply(.place(GridPosition(row: 0, col: 0), letter: 3), to: board)
        #expect(after == board)  // 변화 없음
    }

    @Test
    func outOfBoundsPositionIsIgnored() {
        let board = EasyAsABCPuzzles.sample
        let after = engine.apply(.place(GridPosition(row: 9, col: 9), letter: 0), to: board)
        #expect(after == board)
    }

    // MARK: - isComplete

    @Test
    func completeSolutionIsComplete() {
        #expect(engine.isComplete(solvedSample()))
    }

    @Test
    func emptyBoardIsNotComplete() {
        #expect(!engine.isComplete(EasyAsABCPuzzles.sample))
    }

    @Test
    func wrongEdgeClueIsNotComplete() {
        // 정답에서 첫 행 첫 글자를 다른 글자로 바꿔 좌측 단서를 깨뜨린다.
        var board = solvedSample()
        // A B C .  →  좌측 단서 A 인데 첫 글자를 C로 바꾸면(중복도 생김) 미완성.
        board[GridPosition(row: 0, col: 0)] = .letter(2)
        #expect(!engine.isComplete(board))
    }

    // MARK: - conflictPositions

    @Test
    func duplicateLetterInRowIsConflict() {
        var board = EasyAsABCPuzzles.sample
        board[GridPosition(row: 0, col: 0)] = .letter(0)
        board[GridPosition(row: 0, col: 1)] = .letter(0)  // 같은 행 A 두 번
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts.contains(GridPosition(row: 0, col: 0)))
        #expect(conflicts.contains(GridPosition(row: 0, col: 1)))
    }

    @Test
    func clueContradictionIsConflict() {
        // 좌측 단서가 A(0)인 행에 첫 글자로 B(1)를 놓으면 확정 위반.
        var board = EasyAsABCPuzzles.sample  // left[0] = 0
        board[GridPosition(row: 0, col: 0)] = .letter(1)
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts.contains(GridPosition(row: 0, col: 0)))
    }

    @Test
    func cleanPartialBoardHasNoConflicts() {
        // 정답의 일부만 채운 상태 — 위반 없음.
        var board = EasyAsABCPuzzles.sample
        board[GridPosition(row: 0, col: 0)] = .letter(0)  // left 단서 A와 일치
        #expect(engine.conflictPositions(in: board).isEmpty)
    }
}
