/// Hitori 규칙:
/// 1. 칠하지 않은(흰) 칸의 숫자는 각 가로줄·세로줄에서 중복될 수 없다.
/// 2. 칠한 칸끼리 가로·세로로 맞붙을 수 없다.
/// 3. 흰 칸 전체가 하나로 (가로·세로로) 이어져야 한다.
///
/// `circle`(흰 칸 확정 메모)은 완료 판정상 흰 칸과 동일하게 취급한다.
public struct HitoriEngine: PuzzleEngine {
    public init() {}

    public func apply(_ move: HitoriBoard.Move, to board: HitoriBoard) -> HitoriBoard {
        switch move {
        case let .toggle(position):
            guard board.contains(position) else { return board }
            var board = board
            board[position] = board[position].next
            return board
        }
    }

    public func isComplete(_ board: HitoriBoard) -> Bool {
        let n = board.size

        // 규칙 1: 흰 칸 숫자가 행·열에서 중복 없음.
        for r in 0..<n {
            var seen = Set<Int>()
            for c in 0..<n where board.marks[r][c].isWhite {
                if !seen.insert(board.numbers[r][c]).inserted { return false }
            }
        }
        for c in 0..<n {
            var seen = Set<Int>()
            for r in 0..<n where board.marks[r][c].isWhite {
                if !seen.insert(board.numbers[r][c]).inserted { return false }
            }
        }

        // 규칙 2: 칠한 칸끼리 인접 금지.
        if !shadedAdjacencies(in: board).isEmpty { return false }

        // 규칙 3: 흰 칸 전체가 하나로 연결.
        return whiteCellsConnected(in: board)
    }

    /// 화면에 빨강으로 표시할 위반 — 사용자가 **직접 만든** 확정 실수만 표시한다.
    /// 가로·세로로 맞붙은 칠한 칸 쌍이 그것이다.
    ///
    /// 같은 줄의 중복 숫자는 일부러 표시하지 않는다 — 히토리 보드는 처음부터 중복으로 가득 차 있고
    /// 그 중복을 칠해 없애는 것이 퍼즐 자체다. 중복을 빨강으로 지적하면 시작하자마자 보드가 빨개져
    /// 부정적 첫인상을 준다(타쿠즈·누리카베에서 잘못 채운 칸이 곧 실수인 것과 달리, 여기서 중복은
    /// "진행 중"일 뿐이다). 완료 판정(`isComplete`)은 여전히 중복을 허용하지 않는다.
    /// 흰 칸 연결성 미달도 "진행 중"일 수 있어 표시하지 않는다.
    public func conflictPositions(in board: HitoriBoard) -> Set<GridPosition> {
        shadedAdjacencies(in: board)
    }

    // MARK: - 헬퍼

    /// 가로·세로로 맞붙은 칠한 칸 전부.
    private func shadedAdjacencies(in board: HitoriBoard) -> Set<GridPosition> {
        let n = board.size
        var result = Set<GridPosition>()
        for r in 0..<n {
            for c in 0..<n where board.marks[r][c] == .shaded {
                let here = GridPosition(row: r, col: c)
                if c + 1 < n, board.marks[r][c + 1] == .shaded {
                    result.insert(here); result.insert(GridPosition(row: r, col: c + 1))
                }
                if r + 1 < n, board.marks[r + 1][c] == .shaded {
                    result.insert(here); result.insert(GridPosition(row: r + 1, col: c))
                }
            }
        }
        return result
    }

    /// 흰 칸(normal·circle)이 가로·세로로 하나의 덩어리로 이어지는가.
    private func whiteCellsConnected(in board: HitoriBoard) -> Bool {
        let n = board.size
        var whiteCount = 0
        var start: GridPosition?
        for r in 0..<n {
            for c in 0..<n where board.marks[r][c].isWhite {
                whiteCount += 1
                if start == nil { start = GridPosition(row: r, col: c) }
            }
        }
        guard let start else { return false }  // 전부 칠해진 보드는 미완성으로 본다.

        var visited = Set<GridPosition>()
        var stack = [start]
        visited.insert(start)
        while let pos = stack.popLast() {
            for n in neighbors(of: pos, size: n) where board.marks[n.row][n.col].isWhite && !visited.contains(n) {
                visited.insert(n)
                stack.append(n)
            }
        }
        return visited.count == whiteCount
    }

    private func neighbors(of p: GridPosition, size n: Int) -> [GridPosition] {
        var result = [GridPosition]()
        if p.row > 0 { result.append(GridPosition(row: p.row - 1, col: p.col)) }
        if p.row < n - 1 { result.append(GridPosition(row: p.row + 1, col: p.col)) }
        if p.col > 0 { result.append(GridPosition(row: p.row, col: p.col - 1)) }
        if p.col < n - 1 { result.append(GridPosition(row: p.row, col: p.col + 1)) }
        return result
    }
}
