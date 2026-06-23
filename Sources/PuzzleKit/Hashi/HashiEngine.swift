/// 하시 규칙:
/// 1. 각 섬에 연결된 다리 수 합계 = 섬의 숫자
/// 2. 다리는 가로 또는 세로만 가능, 최대 2개
/// 3. 두 섬 사이에 다른 섬이 없어야 한다
/// 4. 다리끼리 교차 불가
/// 5. 모든 섬이 하나의 네트워크로 연결되어야 한다
public struct HashiEngine: PuzzleEngine {
    public init() {}

    public func apply(_ move: HashiBoard.Move, to board: HashiBoard) -> HashiBoard {
        switch move {
        case let .toggleBridge(rawA, rawB):
            let (a, b) = normalized(rawA, rawB)

            guard board.island(at: a) != nil, board.island(at: b) != nil else { return board }
            guard a.row == b.row || a.col == b.col else { return board }

            // 두 섬 사이에 다른 섬이 없어야 한다
            let inner = innerPositions(from: a, to: b)
            guard !inner.contains(where: { board.island(at: $0) != nil }) else { return board }

            var board = board

            if let idx = board.bridges.firstIndex(where: {
                ($0.a == a && $0.b == b) || ($0.a == b && $0.b == a)
            }) {
                if board.bridges[idx].count >= 2 {
                    board.bridges.remove(at: idx)
                } else {
                    board.bridges[idx].count += 1
                }
            } else {
                let candidate = HashiBoard.Bridge(a: a, b: b, count: 1)
                guard !crosses(candidate, existingBridges: board.bridges) else { return board }
                board.bridges.append(candidate)
            }
            return board
        }
    }

    public func isComplete(_ board: HashiBoard) -> Bool {
        guard board.islands.allSatisfy({ board.bridgeCount(at: $0.position) == $0.required }) else {
            return false
        }
        return isFullyConnected(board)
    }

    /// 요구 수를 초과한 섬 위치. 아직 미달인 섬은 진행 중이므로 충돌 아님.
    public func conflictPositions(in board: HashiBoard) -> Set<GridPosition> {
        Set(
            board.islands
                .filter { board.bridgeCount(at: $0.position) > $0.required }
                .map(\.position)
        )
    }

    // MARK: - Helpers

    private func normalized(_ a: GridPosition, _ b: GridPosition) -> (GridPosition, GridPosition) {
        if a.row < b.row || (a.row == b.row && a.col < b.col) { return (a, b) }
        return (b, a)
    }

    private func innerPositions(from a: GridPosition, to b: GridPosition) -> [GridPosition] {
        if a.row == b.row {
            return (min(a.col, b.col) + 1 ..< max(a.col, b.col)).map {
                GridPosition(row: a.row, col: $0)
            }
        } else {
            return (min(a.row, b.row) + 1 ..< max(a.row, b.row)).map {
                GridPosition(row: $0, col: a.col)
            }
        }
    }

    private func crosses(_ bridge: HashiBoard.Bridge, existingBridges: [HashiBoard.Bridge]) -> Bool {
        existingBridges.contains { bridgesCross(bridge, $0) }
    }

    private func bridgesCross(_ p: HashiBoard.Bridge, _ q: HashiBoard.Bridge) -> Bool {
        guard p.isHorizontal != q.isHorizontal else { return false }
        let h = p.isHorizontal ? p : q
        let v = p.isHorizontal ? q : p
        let row = h.a.row
        let c1 = min(h.a.col, h.b.col), c2 = max(h.a.col, h.b.col)
        let col = v.a.col
        let r1 = min(v.a.row, v.b.row), r2 = max(v.a.row, v.b.row)
        return c1 < col && col < c2 && r1 < row && row < r2
    }

    private func isFullyConnected(_ board: HashiBoard) -> Bool {
        guard let first = board.islands.first else { return true }
        var visited = Set<GridPosition>()
        var queue = [first.position]
        visited.insert(first.position)
        while !queue.isEmpty {
            let current = queue.removeFirst()
            for bridge in board.bridges where bridge.a == current || bridge.b == current {
                let next = bridge.a == current ? bridge.b : bridge.a
                if visited.insert(next).inserted { queue.append(next) }
            }
        }
        return visited.count == board.islands.count
    }
}
