import Testing
import PuzzleKit

/// 테스트용 최소 보드: 정수 카운터 하나.
struct CounterBoard: PuzzleBoard {
    enum Move: Equatable, Sendable {
        case increment
        case noop
    }
    var value = 0
}

struct PuzzleSessionTests {
    @Test
    func pushRecordsHistory() {
        var session = PuzzleSession(board: CounterBoard(value: 0))

        let changed = session.push(CounterBoard(value: 1))
        #expect(changed)
        #expect(session.current.value == 1)
        #expect(session.canUndo)
        #expect(!session.canRedo)
    }

    @Test
    func pushIgnoresUnchangedBoard() {
        var session = PuzzleSession(board: CounterBoard(value: 0))

        let changed = session.push(CounterBoard(value: 0))
        #expect(!changed)
        #expect(!session.canUndo)
    }

    @Test
    func undoRestoresPreviousBoard() {
        var session = PuzzleSession(board: CounterBoard(value: 0))
        session.push(CounterBoard(value: 1))
        session.push(CounterBoard(value: 2))

        session.undo()
        #expect(session.current.value == 1)
        #expect(session.canRedo)

        session.undo()
        #expect(session.current.value == 0)
        #expect(!session.canUndo)
    }

    @Test
    func redoReappliesUndoneBoard() {
        var session = PuzzleSession(board: CounterBoard(value: 0))
        session.push(CounterBoard(value: 1))
        session.undo()

        session.redo()
        #expect(session.current.value == 1)
        #expect(!session.canRedo)
    }

    @Test
    func newMoveClearsRedoStack() {
        var session = PuzzleSession(board: CounterBoard(value: 0))
        session.push(CounterBoard(value: 1))
        session.undo()
        session.push(CounterBoard(value: 5))

        #expect(!session.canRedo)
        #expect(session.current.value == 5)
    }

    @Test
    func undoRedoOnEmptyStacksDoesNothing() {
        var session = PuzzleSession(board: CounterBoard(value: 0))

        session.undo()
        session.redo()
        #expect(session.current.value == 0)
    }
}
