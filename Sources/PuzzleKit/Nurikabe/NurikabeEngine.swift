/// 누리카베 규칙:
/// 1. 모든 칸은 바다 또는 섬이다 (빈 칸이 없어야 완료).
/// 2. 각 섬(상하좌우로 연결된 섬 칸 묶음)은 단서를 정확히 1개 포함한다.
/// 3. 섬의 칸 수 = 그 단서의 숫자.
/// 4. 모든 바다가 하나로 연결된다.
/// 5. 2×2 바다 블록이 없다.
///
/// 서로 다른 섬이 맞닿지 않는다(규칙 2의 따름정리 — 두 단서가 한 묶음에 들면 규칙 2 위반).
public struct NurikabeEngine: PuzzleEngine {
    public init() {}

    public func apply(_ move: NurikabeBoard.Move, to board: NurikabeBoard) -> NurikabeBoard {
        switch move {
        case let .toggle(position):
            // 단서 칸은 고정 섬 — 토글 불가 (변화 없음 → Shell soft 햅틱)
            guard board.contains(position), !board.isClue(position) else { return board }
            var board = board
            board[position] = board[position].next
            return board
        }
    }

    public func isComplete(_ board: NurikabeBoard) -> Bool {
        let size = board.size

        // 1. 빈 칸이 하나라도 있으면 미완성
        for row in 0..<size where board.marks[row].contains(.empty) {
            return false
        }

        // 2·3. 섬마다 단서 정확히 1개 + 크기 일치
        var seen = [[Bool]](repeating: [Bool](repeating: false, count: size), count: size)
        var seaCount = 0
        for row in 0..<size {
            for col in 0..<size {
                let pos = GridPosition(row: row, col: col)
                switch board[pos] {
                case .sea:
                    seaCount += 1
                case .island where !seen[row][col]:
                    let region = floodFill(from: pos, in: board, matching: .island, visited: &seen)
                    let clues = region.filter { board.isClue($0) }
                    guard clues.count == 1, region.count == clues[0].clueCount(in: board) else {
                        return false
                    }
                default:
                    break
                }
            }
        }

        // 4. 바다 단일 연결 (바다가 없을 수는 없지만 방어적으로 처리)
        if seaCount > 0, !isSeaConnected(board, seaCount: seaCount) { return false }

        // 5. 2×2 바다 블록 없음
        if hasSeaSquare(board) { return false }

        return true
    }

    /// 확정적으로 잘못된 칸 — 화면에 빨강으로 표시할 위반만. (진행 중일 수 있는 위반은 제외)
    /// ① 2×2 바다 블록 ② 단서를 2개 이상 포함하거나 크기가 단서를 초과한 섬.
    public func conflictPositions(in board: NurikabeBoard) -> Set<GridPosition> {
        let size = board.size
        var conflicts = Set<GridPosition>()

        // ① 2×2 전부 바다 → 네 칸 모두 위반
        for row in 0..<(size - 1) {
            for col in 0..<(size - 1) {
                let square = [
                    GridPosition(row: row, col: col),
                    GridPosition(row: row, col: col + 1),
                    GridPosition(row: row + 1, col: col),
                    GridPosition(row: row + 1, col: col + 1),
                ]
                if square.allSatisfy({ board[$0] == .sea }) {
                    conflicts.formUnion(square)
                }
            }
        }

        // ② 섬: 단서 2개 이상이거나 크기가 단서를 초과하면 확정 위반 (부족은 진행 중 → 제외)
        var seen = [[Bool]](repeating: [Bool](repeating: false, count: size), count: size)
        for row in 0..<size {
            for col in 0..<size {
                let pos = GridPosition(row: row, col: col)
                guard board[pos] == .island, !seen[row][col] else { continue }
                let region = floodFill(from: pos, in: board, matching: .island, visited: &seen)
                let clues = region.filter { board.isClue($0) }
                if clues.count >= 2 {
                    conflicts.formUnion(region)
                } else if clues.count == 1, region.count > clues[0].clueCount(in: board) {
                    conflicts.formUnion(region)
                }
            }
        }

        return conflicts
    }

    // MARK: - 연결성 헬퍼

    /// `position`에서 시작해 같은 마크로 4방향 연결된 칸 묶음. `visited`를 갱신한다.
    private func floodFill(
        from position: GridPosition,
        in board: NurikabeBoard,
        matching mark: NurikabeBoard.Mark,
        visited: inout [[Bool]]
    ) -> [GridPosition] {
        var stack = [position]
        var region = [GridPosition]()
        visited[position.row][position.col] = true
        while let pos = stack.popLast() {
            region.append(pos)
            for next in neighbors(of: pos, size: board.size) where !visited[next.row][next.col] && board[next] == mark {
                visited[next.row][next.col] = true
                stack.append(next)
            }
        }
        return region
    }

    private func isSeaConnected(_ board: NurikabeBoard, seaCount: Int) -> Bool {
        let size = board.size
        // 첫 바다 칸을 찾아 플러드필 — 도달한 바다 수가 전체와 같아야 단일 연결
        var start: GridPosition?
        outer: for row in 0..<size {
            for col in 0..<size where board.marks[row][col] == .sea {
                start = GridPosition(row: row, col: col)
                break outer
            }
        }
        guard let start else { return true }
        var visited = [[Bool]](repeating: [Bool](repeating: false, count: size), count: size)
        let reached = floodFill(from: start, in: board, matching: .sea, visited: &visited)
        return reached.count == seaCount
    }

    private func hasSeaSquare(_ board: NurikabeBoard) -> Bool {
        let size = board.size
        for row in 0..<(size - 1) {
            for col in 0..<(size - 1) {
                if board.marks[row][col] == .sea,
                   board.marks[row][col + 1] == .sea,
                   board.marks[row + 1][col] == .sea,
                   board.marks[row + 1][col + 1] == .sea {
                    return true
                }
            }
        }
        return false
    }

    private func neighbors(of position: GridPosition, size: Int) -> [GridPosition] {
        var result = [GridPosition]()
        if position.row > 0 { result.append(GridPosition(row: position.row - 1, col: position.col)) }
        if position.row < size - 1 { result.append(GridPosition(row: position.row + 1, col: position.col)) }
        if position.col > 0 { result.append(GridPosition(row: position.row, col: position.col - 1)) }
        if position.col < size - 1 { result.append(GridPosition(row: position.row, col: position.col + 1)) }
        return result
    }
}

private extension GridPosition {
    /// 이 단서 칸의 숫자 (region 검사용 — 호출 측이 단서 칸임을 보장).
    func clueCount(in board: NurikabeBoard) -> Int {
        board.clue(at: self)?.count ?? 0
    }
}
