/// 하시 솔버. 인접한 섬 쌍(교차 가능성이 있는 잠재 다리)마다 0/1/2개를 할당하는
/// 백트래킹으로 해를 센다.
///
/// 가지치기:
/// - 섬의 현재 다리 수가 요구치를 초과하면 중단
/// - 남은 후보로도 요구치를 채울 수 없으면 중단
/// - 다리는 서로 교차할 수 없다
/// 모든 섬의 차수가 정확히 맞고 전체가 하나로 연결되면 해 1개.
public struct HashiSolver: PuzzleSolver {
    public init() {}

    /// 두 섬을 잇는 잠재 다리 (사이에 다른 섬·교차 없음은 후보 생성 시 보장).
    private struct Edge {
        let a: GridPosition
        let b: GridPosition
        let horizontal: Bool
    }

    public func solutionCount(_ board: HashiBoard, limit: Int) -> Int {
        let edges = candidateEdges(board)
        let positions = board.islands.map(\.position)
        let required = Dictionary(uniqueKeysWithValues: board.islands.map { ($0.position, $0.required) })

        // 각 섬에 닿는 엣지 인덱스 목록 (남은 용량 가지치기에 사용)
        var incident = [GridPosition: [Int]]()
        for (i, edge) in edges.enumerated() {
            incident[edge.a, default: []].append(i)
            incident[edge.b, default: []].append(i)
        }

        var counts = [Int](repeating: 0, count: edges.count)
        var degree = [GridPosition: Int]()
        for position in positions { degree[position] = 0 }

        var found = 0
        assign(
            edgeIndex: 0,
            edges: edges,
            counts: &counts,
            degree: &degree,
            required: required,
            incident: incident,
            positions: positions,
            found: &found,
            limit: limit
        )
        return found
    }

    private func assign(
        edgeIndex: Int,
        edges: [Edge],
        counts: inout [Int],
        degree: inout [GridPosition: Int],
        required: [GridPosition: Int],
        incident: [GridPosition: [Int]],
        positions: [GridPosition],
        found: inout Int,
        limit: Int
    ) {
        guard found < limit else { return }

        guard edgeIndex < edges.count else {
            // 모든 엣지 확정 — 차수가 전부 맞고 연결되어 있으면 해
            for position in positions where degree[position] != required[position] { return }
            if isConnected(positions: positions, edges: edges, counts: counts) { found += 1 }
            return
        }

        let edge = edges[edgeIndex]
        for n in 0...2 {
            // 교차: 이 엣지에 다리를 놓으면 이미 놓인 교차 엣지와 충돌
            if n > 0 && crossesPlaced(edgeIndex, edges: edges, counts: counts) { break }

            // 차수 초과 가지치기
            if degree[edge.a]! + n > required[edge.a]! { break }
            if degree[edge.b]! + n > required[edge.b]! { break }

            counts[edgeIndex] = n
            degree[edge.a]! += n
            degree[edge.b]! += n

            if feasibleRemaining(after: edgeIndex, edges: edges, counts: counts, degree: degree, required: required, incident: incident) {
                assign(edgeIndex: edgeIndex + 1, edges: edges, counts: &counts, degree: &degree, required: required, incident: incident, positions: positions, found: &found, limit: limit)
            }

            degree[edge.a]! -= n
            degree[edge.b]! -= n
            counts[edgeIndex] = 0
            if found >= limit { return }
        }
    }

    /// 아직 확정 전인 엣지들로 각 섬의 부족분을 채울 수 있는지 (상한 검사).
    private func feasibleRemaining(
        after edgeIndex: Int,
        edges: [Edge],
        counts: [Int],
        degree: [GridPosition: Int],
        required: [GridPosition: Int],
        incident: [GridPosition: [Int]]
    ) -> Bool {
        for (position, req) in required {
            let need = req - degree[position]!
            guard need >= 0 else { return false }
            // 이 섬에 닿는 아직 미확정(인덱스 > edgeIndex) 엣지들의 최대 추가 용량
            var capacity = 0
            for i in (incident[position] ?? []) where i > edgeIndex {
                capacity += 2
            }
            if capacity < need { return false }
        }
        return true
    }

    // MARK: - 후보 엣지

    /// 같은 행/열에서 인접한(사이에 다른 섬이 없는) 섬 쌍.
    private func candidateEdges(_ board: HashiBoard) -> [Edge] {
        var edges = [Edge]()
        let islands = board.islands

        for i in 0..<islands.count {
            for j in (i + 1)..<islands.count {
                let a = islands[i].position
                let b = islands[j].position
                if a.row == b.row {
                    let lo = min(a.col, b.col), hi = max(a.col, b.col)
                    let between = islands.contains { $0.position.row == a.row && lo < $0.position.col && $0.position.col < hi }
                    if !between {
                        edges.append(Edge(a: a, b: b, horizontal: true))
                    }
                } else if a.col == b.col {
                    let lo = min(a.row, b.row), hi = max(a.row, b.row)
                    let between = islands.contains { $0.position.col == a.col && lo < $0.position.row && $0.position.row < hi }
                    if !between {
                        edges.append(Edge(a: a, b: b, horizontal: false))
                    }
                }
            }
        }
        return edges
    }

    /// edgeIndex 엣지가 이미 다리가 놓인(count>0) 다른 엣지와 교차하는가.
    private func crossesPlaced(_ edgeIndex: Int, edges: [Edge], counts: [Int]) -> Bool {
        let e = edges[edgeIndex]
        for (i, other) in edges.enumerated() where i != edgeIndex && counts[i] > 0 {
            if edgesCross(e, other) { return true }
        }
        return false
    }

    private func edgesCross(_ p: Edge, _ q: Edge) -> Bool {
        guard p.horizontal != q.horizontal else { return false }
        let h = p.horizontal ? p : q
        let v = p.horizontal ? q : p
        let row = h.a.row
        let c1 = min(h.a.col, h.b.col), c2 = max(h.a.col, h.b.col)
        let col = v.a.col
        let r1 = min(v.a.row, v.b.row), r2 = max(v.a.row, v.b.row)
        return c1 < col && col < c2 && r1 < row && row < r2
    }

    // MARK: - 연결성

    private func isConnected(positions: [GridPosition], edges: [Edge], counts: [Int]) -> Bool {
        guard let start = positions.first else { return true }
        var adjacency = [GridPosition: [GridPosition]]()
        for (i, edge) in edges.enumerated() where counts[i] > 0 {
            adjacency[edge.a, default: []].append(edge.b)
            adjacency[edge.b, default: []].append(edge.a)
        }
        var visited: Set<GridPosition> = [start]
        var queue = [start]
        while !queue.isEmpty {
            let current = queue.removeFirst()
            for next in adjacency[current] ?? [] where visited.insert(next).inserted {
                queue.append(next)
            }
        }
        return visited.count == positions.count
    }
}
