import Testing
import PuzzleKit

struct ShikakuEngineTests {
    let engine = ShikakuEngine()

    /// 4×4, 풀이: 위 2행(왼 4 / 오른 4), 아래 2행(왼 4 / 오른 4)
    private var board: ShikakuBoard {
        ShikakuBoard(
            size: 4,
            clues: [
                .init(position: GridPosition(row: 0, col: 0), area: 4),
                .init(position: GridPosition(row: 1, col: 3), area: 4),
                .init(position: GridPosition(row: 2, col: 1), area: 4),
                .init(position: GridPosition(row: 3, col: 2), area: 4),
            ]
        )
    }

    private func draw(_ board: ShikakuBoard, _ a: (Int, Int), _ b: (Int, Int)) -> ShikakuBoard {
        engine.apply(
            .draw(
                from: GridPosition(row: a.0, col: a.1),
                to: GridPosition(row: b.0, col: b.1)
            ),
            to: board
        )
    }

    // MARK: - draw

    @Test
    func drawNormalizesCorners() {
        // 오른쪽 아래에서 왼쪽 위로 드래그해도 같은 직사각형
        let result = draw(board, (1, 1), (0, 0))
        #expect(result.rects == [ShikakuBoard.Rect(
            from: GridPosition(row: 0, col: 0),
            to: GridPosition(row: 1, col: 1)
        )])
    }

    @Test
    func drawWithoutClueIsIgnored() {
        // (2,2)-(3,3)에는 단서 (3,2) 하나… 아니, (2,2),(2,3),(3,2),(3,3) 중 단서는 (3,2) 1개 → 적용됨
        // 단서가 없는 영역: (0,1)-(0,2)
        let result = draw(board, (0, 1), (0, 2))
        #expect(result.rects.isEmpty)
    }

    @Test
    func drawWithTwoCluesIsIgnored() {
        // (0,0)-(1,3)은 단서 2개 포함
        let result = draw(board, (0, 0), (1, 3))
        #expect(result.rects.isEmpty)
    }

    @Test
    func drawStartingInsideRectReplacesIt() {
        var current = draw(board, (0, 0), (1, 1))
        #expect(current.rects.count == 1)

        // 기존 직사각형 내부에서 시작 → 대체된다
        current = draw(current, (0, 0), (0, 3))
        #expect(current.rects == [ShikakuBoard.Rect(
            from: GridPosition(row: 0, col: 0),
            to: GridPosition(row: 0, col: 3)
        )])
    }

    @Test
    func drawStartingOutsideCannotOverlapExistingRect() {
        var current = draw(board, (0, 0), (1, 1))
        #expect(current.rects.count == 1)

        // 빈 영역에서 시작해서 기존 직사각형을 침범 → 무시 (보드 변화 없음)
        let result = draw(current, (0, 2), (1, 1))
        #expect(result.rects.count == 1)
        #expect(result.rects == current.rects)
    }

    @Test
    func wrongAreaRectIsStillDrawn() {
        // 넓이 2 ≠ 단서 4 — 그려는 진다 (탐색 허용), 완료만 안 될 뿐
        let result = draw(board, (0, 0), (0, 1))
        #expect(result.rects.count == 1)
        #expect(!engine.isComplete(result))
    }

    // MARK: - remove

    @Test
    func removeDeletesRectContainingPosition() {
        var current = draw(board, (0, 0), (1, 1))
        current = engine.apply(.remove(at: GridPosition(row: 1, col: 0)), to: current)
        #expect(current.rects.isEmpty)
    }

    @Test
    func removeOnEmptyCellIsIgnored() {
        let result = engine.apply(.remove(at: GridPosition(row: 3, col: 3)), to: board)
        #expect(result == board)
    }

    // MARK: - isComplete

    @Test
    func solvedBoardIsComplete() {
        var current = draw(board, (0, 0), (1, 1))
        current = draw(current, (0, 2), (1, 3))
        current = draw(current, (2, 0), (3, 1))
        current = draw(current, (2, 2), (3, 3))
        #expect(engine.isComplete(current))
    }

    @Test
    func uncoveredCellsAreNotComplete() {
        var current = draw(board, (0, 0), (1, 1))
        current = draw(current, (0, 2), (1, 3))
        #expect(!engine.isComplete(current))
    }

    @Test
    func sampleSolutionIsComplete() {
        var current = ShikakuPuzzles.sample
        current = draw(current, (0, 0), (1, 2))
        current = draw(current, (0, 3), (1, 5))
        current = draw(current, (2, 0), (3, 1))
        current = draw(current, (2, 2), (3, 5))
        current = draw(current, (4, 0), (5, 3))
        current = draw(current, (4, 4), (5, 5))
        #expect(engine.isComplete(current))
    }

    // MARK: - conflictPositions

    @Test
    func wrongAreaRectIsConflict() {
        let result = draw(board, (0, 0), (0, 1))  // 넓이 2 ≠ 단서 4
        let conflicts = engine.conflictPositions(in: result)
        #expect(conflicts == [GridPosition(row: 0, col: 0), GridPosition(row: 0, col: 1)])
    }

    @Test
    func correctRectIsNotConflict() {
        let result = draw(board, (0, 0), (1, 1))
        #expect(engine.conflictPositions(in: result).isEmpty)
    }
}
