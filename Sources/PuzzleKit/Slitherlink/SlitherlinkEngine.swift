/// 슬리더링크 규칙:
/// 1. 각 숫자 칸은 그 칸을 둘러싼 네 변 중 정확히 숫자만큼이 선(line)이어야 한다.
/// 2. 선들은 끊기지 않고 분기(Y자) 없이 — 즉 모든 점의 선 차수가 0 또는 2여야 한다.
/// 3. 모든 선이 하나의 닫힌 고리(폐곡선)를 이뤄야 한다. 작은 고리 여럿은 안 된다.
///
/// X 표시는 플레이어 메모일 뿐이라 규칙·완료 판정에 영향을 주지 않는다.
public struct SlitherlinkEngine: PuzzleEngine {
    public init() {}

    public func apply(_ move: SlitherlinkBoard.Move, to board: SlitherlinkBoard) -> SlitherlinkBoard {
        switch move {
        case let .toggleEdge(edge):
            guard board.isValid(edge) else { return board }
            var board = board
            board.setState(board.state(of: edge).next, of: edge)
            return board
        }
    }

    public func isComplete(_ board: SlitherlinkBoard) -> Bool {
        // 1. 모든 숫자 조건 만족
        for clue in board.clues where board.lineCount(around: clue.position) != clue.count {
            return false
        }

        // 2. 점의 선 차수 수집
        let n = board.size
        let dotCols = n + 1
        func dot(_ r: Int, _ c: Int) -> Int { r * dotCols + c }

        var degree = [Int](repeating: 0, count: dotCols * dotCols)
        var lineEdges = 0
        for r in 0...n {
            for c in 0..<n where board.horizontal[r][c] == .line {
                degree[dot(r, c)] += 1
                degree[dot(r, c + 1)] += 1
                lineEdges += 1
            }
        }
        for r in 0..<n {
            for c in 0...n where board.vertical[r][c] == .line {
                degree[dot(r, c)] += 1
                degree[dot(r + 1, c)] += 1
                lineEdges += 1
            }
        }

        // 고리가 하나도 없으면 미완성
        guard lineEdges > 0 else { return false }

        // 모든 점은 차수 0 또는 2 (분기·꼬리 없음)
        var totalDeg2 = 0
        for d in degree {
            if d != 0 && d != 2 { return false }
            if d == 2 { totalDeg2 += 1 }
        }

        // 3. 단일 고리 — 한 점에서 출발해 닿는 차수-2 점이 전부여야 한다
        return isSingleLoop(board: board, degree: degree, dot: dot, totalDeg2: totalDeg2)
    }

    /// 요구치를 확정적으로 어긴 숫자 칸. 선이 너무 많거나(>숫자), X 때문에 더는
    /// 숫자를 채울 수 없는 칸만 표시한다. 아직 채우는 중인 칸은 위반이 아니다.
    public func conflictPositions(in board: SlitherlinkBoard) -> Set<GridPosition> {
        var result = Set<GridPosition>()
        for clue in board.clues {
            var lines = 0, blocked = 0
            for edge in board.edges(around: clue.position) {
                switch board.state(of: edge) {
                case .line: lines += 1
                case .cross: blocked += 1
                case .empty: break
                }
            }
            // 선이 숫자보다 많거나, 남은 변(4-blocked)으로도 숫자를 못 채우면 확정 위반.
            if lines > clue.count || (4 - blocked) < clue.count {
                result.insert(clue.position)
            }
        }
        return result
    }

    /// 완성 축하 스윕 길이(초). 고리가 길수록 길게 — 작은 고리 1.5초, 큰 고리 2.0초.
    public func celebrationDuration(_ board: SlitherlinkBoard) -> Double {
        var edges = 0
        for row in board.horizontal { edges += row.reduce(0) { $0 + ($1 == .line ? 1 : 0) } }
        for row in board.vertical { edges += row.reduce(0) { $0 + ($1 == .line ? 1 : 0) } }
        // 16변(작은 고리) → 1.5초, 56변(큰 고리) → 2.0초, 선형 보간 후 클램프.
        let t = (Double(edges) - 16) / 40
        return min(2.0, max(1.5, 1.5 + 0.5 * t))
    }

    /// 완료 팝업은 스윕이 끝난 뒤에 띄운다 — 지연을 스윕 길이와 같게 맞춘다.
    public func completionPopupDelay(_ board: SlitherlinkBoard) -> Duration {
        .seconds(celebrationDuration(board))
    }

    // MARK: - Helpers

    private func isSingleLoop(
        board: SlitherlinkBoard,
        degree: [Int],
        dot: (Int, Int) -> Int,
        totalDeg2: Int
    ) -> Bool {
        let n = board.size
        let dotCols = n + 1

        // 차수-2 점들의 인접 리스트 (선 변으로만 연결)
        var adjacency = [[Int]](repeating: [], count: dotCols * dotCols)
        for r in 0...n {
            for c in 0..<n where board.horizontal[r][c] == .line {
                let a = dot(r, c), b = dot(r, c + 1)
                adjacency[a].append(b)
                adjacency[b].append(a)
            }
        }
        for r in 0..<n {
            for c in 0...n where board.vertical[r][c] == .line {
                let a = dot(r, c), b = dot(r + 1, c)
                adjacency[a].append(b)
                adjacency[b].append(a)
            }
        }

        // 시작점: 차수 2인 아무 점
        guard let start = degree.firstIndex(where: { $0 == 2 }) else { return false }
        var visited = Set<Int>([start])
        var queue = [start]
        while let current = queue.popLast() {
            for next in adjacency[current] where visited.insert(next).inserted {
                queue.append(next)
            }
        }
        // 닿은 점 수가 전체 차수-2 점 수와 같아야 단일 고리
        return visited.count == totalDeg2
    }
}
