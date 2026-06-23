/// 타쿠즈 솔버. 빈 칸을 0/1로 분기하는 백트래킹으로 해를 센다.
///
/// 각 분기에서 `TakuzuEngine.conflictPositions`로 부분 보드의 실현 가능성을
/// 확인해 가지치기한다 (3연속·개수 초과·이미 채워진 제약 위반이 있으면 중단).
/// 보드가 작아(6×6, 8×8) 이 단순 백트래킹으로 충분히 빠르다.
public struct TakuzuSolver: PuzzleSolver {
    private let engine = TakuzuEngine()

    public init() {}

    public func solutionCount(_ board: TakuzuBoard, limit: Int) -> Int {
        var found = 0
        search(board, found: &found, limit: limit)
        return found
    }

    private func search(_ board: TakuzuBoard, found: inout Int, limit: Int) {
        guard found < limit else { return }

        // 확정적 위반이 있으면 이 가지는 죽었다
        guard engine.conflictPositions(in: board).isEmpty else { return }

        guard let pos = firstEmpty(board) else {
            // 빈 칸이 없다 — 완성 여부를 최종 규칙으로 확인 (중복 줄 포함)
            if engine.isComplete(board) { found += 1 }
            return
        }

        for value in [TakuzuBoard.Cell.zero, .one] {
            var next = board
            next[pos] = value
            search(next, found: &found, limit: limit)
            if found >= limit { return }
        }
    }

    private func firstEmpty(_ board: TakuzuBoard) -> GridPosition? {
        for row in 0..<board.size {
            for col in 0..<board.size where board.cells[row][col] == .empty {
                return GridPosition(row: row, col: col)
            }
        }
        return nil
    }
}
