import Testing
import PuzzleKit

@Suite("SlitherlinkEngine")
struct SlitherlinkEngineTests {
    let engine = SlitherlinkEngine()

    // MARK: - toggle 순환

    @Test func toggleCyclesEmptyLineCrossEmpty() {
        var board = SlitherlinkBoard(size: 2, clues: [])
        let edge = SlitherlinkBoard.Edge.horizontal(row: 0, col: 0)
        #expect(board.state(of: edge) == .empty)
        board = engine.apply(.toggleEdge(edge), to: board)
        #expect(board.state(of: edge) == .line)
        board = engine.apply(.toggleEdge(edge), to: board)
        #expect(board.state(of: edge) == .cross)
        board = engine.apply(.toggleEdge(edge), to: board)
        #expect(board.state(of: edge) == .empty)
    }

    @Test func rejectsOutOfRangeEdge() {
        let board = SlitherlinkBoard(size: 2, clues: [])
        // 가로 변의 row 범위는 0...2, col 범위는 0..<2
        let bad = SlitherlinkBoard.Edge.horizontal(row: 0, col: 2)
        let result = engine.apply(.toggleEdge(bad), to: board)
        #expect(result == board)
    }

    // MARK: - 완료 판정

    /// 1×1 보드의 유일한 고리: 네 변 모두. clue (0,0)=4.
    @Test func completesSingleCellLoop() {
        var board = SlitherlinkBoard(size: 1, clues: [.init(position: .init(row: 0, col: 0), count: 4)])
        #expect(!engine.isComplete(board))
        for edge in board.edges(around: .init(row: 0, col: 0)) {
            board = engine.apply(.toggleEdge(edge), to: board)
        }
        #expect(engine.isComplete(board))
    }

    @Test func notCompleteWithDanglingEnd() {
        // 변 하나만 그으면 양 끝 점이 차수 1 (꼬리) → 미완성
        var board = SlitherlinkBoard(size: 1, clues: [])
        board = engine.apply(.toggleEdge(.horizontal(row: 0, col: 0)), to: board)
        #expect(!engine.isComplete(board))
    }

    @Test func notCompleteWhenClueUnsatisfied() {
        // 고리는 완성됐지만 숫자가 안 맞으면 미완성
        var board = SlitherlinkBoard(size: 1, clues: [.init(position: .init(row: 0, col: 0), count: 3)])
        for edge in board.edges(around: .init(row: 0, col: 0)) {
            board = engine.apply(.toggleEdge(edge), to: board)
        }
        // 네 변 다 그으면 lineCount=4 != 3
        #expect(!engine.isComplete(board))
    }

    @Test func twoSeparateLoopsNotComplete() {
        // 2×2에서 두 칸이 각자 작은 고리를 만들면(분리) 단일 고리가 아님
        var board = SlitherlinkBoard(size: 2, clues: [])
        // 칸(0,0)의 네 변 + 칸(1,1)의 네 변 → 두 개의 1칸 고리
        for edge in board.edges(around: .init(row: 0, col: 0)) {
            board = engine.apply(.toggleEdge(edge), to: board)
        }
        for edge in board.edges(around: .init(row: 1, col: 1)) {
            board = engine.apply(.toggleEdge(edge), to: board)
        }
        // 모든 점 차수 0/2지만 두 성분 → 단일 고리 아님
        #expect(!engine.isComplete(board))
    }

    // MARK: - conflictPositions

    @Test func zeroClueWithLineIsConflict() {
        var board = SlitherlinkBoard(size: 2, clues: [.init(position: .init(row: 0, col: 0), count: 0)])
        #expect(engine.conflictPositions(in: board).isEmpty)
        board = engine.apply(.toggleEdge(.horizontal(row: 0, col: 0)), to: board)
        #expect(engine.conflictPositions(in: board).contains(.init(row: 0, col: 0)))
    }

    @Test func crossesBlockingClueIsConflict() {
        // clue 3인데 X를 두 개 두면 남은 변 2개로 3을 못 채움 → 확정 위반
        var board = SlitherlinkBoard(size: 1, clues: [.init(position: .init(row: 0, col: 0), count: 3)])
        board = engine.apply(.toggleEdge(.horizontal(row: 0, col: 0)), to: board) // line
        board = engine.apply(.toggleEdge(.horizontal(row: 0, col: 0)), to: board) // cross
        board = engine.apply(.toggleEdge(.horizontal(row: 1, col: 0)), to: board) // line
        board = engine.apply(.toggleEdge(.horizontal(row: 1, col: 0)), to: board) // cross
        #expect(engine.conflictPositions(in: board).contains(.init(row: 0, col: 0)))
    }
}
