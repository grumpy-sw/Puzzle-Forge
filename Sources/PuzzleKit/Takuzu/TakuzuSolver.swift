/// 타쿠즈 솔버. 빈 칸을 0/1로 분기하는 백트래킹으로 해를 센다.
///
/// 한 칸을 채울 때마다 **방금 놓은 칸이 지나는 행·열만** 국소적으로 검사해 가지치기한다
/// (3연속·개수 초과·인접 제약 위반·완성 줄 중복). 보드를 통째로 복사하지 않고 평탄한
/// `[Int8]` 격자를 제자리에서 변경·복원하므로, 노드마다 전 보드를 다시 훑던 이전 구현보다
/// 훨씬 빠르다. 주어진 칸들끼리의 정합성은 탐색 전에 한 번만 확인한다.
public struct TakuzuSolver: PuzzleSolver {
    private let engine = TakuzuEngine()

    public init() {}

    public func solutionCount(_ board: TakuzuBoard, limit: Int) -> Int {
        guard limit > 0 else { return 0 }
        // 주어진 칸들끼리 이미 규칙을 위반하면(3연속·개수 초과·제약 위반·완성 줄 중복) 해가 없다.
        // 탐색은 빈 칸이 채워지는 줄만 검사하므로, 빈 칸이 닿지 않는 위반은 여기서 한 번에 거른다.
        guard engine.conflictPositions(in: board).isEmpty else { return 0 }
        return Search(board).count(limit: limit)
    }
}

// MARK: - 탐색 상태

/// 평탄한 정수 격자 위에서 제자리 백트래킹을 수행하는 가변 탐색 상태.
/// 격자는 -1(빈칸)/0/1, 인덱스는 `row * size + col`.
private final class Search {
    let size: Int
    let half: Int
    var grid: [Int8]
    /// 칸별 인접 제약: (파트너 인덱스, 같아야 하면 true).
    let constraints: [[(partner: Int, equal: Bool)]]

    init(_ board: TakuzuBoard) {
        let n = board.size
        size = n
        half = n / 2
        var cells = [Int8](repeating: -1, count: n * n)
        for r in 0..<n {
            for c in 0..<n {
                switch board.cells[r][c] {
                case .zero: cells[r * n + c] = 0
                case .one: cells[r * n + c] = 1
                case .empty: break
                }
            }
        }
        grid = cells

        var table = [[(partner: Int, equal: Bool)]](repeating: [], count: n * n)
        for k in board.constraints {
            let a = k.a.row * n + k.a.col
            let b = k.b.row * n + k.b.col
            let equal = k.kind == .equal
            table[a].append((partner: b, equal: equal))
            table[b].append((partner: a, equal: equal))
        }
        constraints = table
    }

    func count(limit: Int) -> Int {
        var found = 0
        search(from: 0, found: &found, limit: limit)
        return found
    }

    /// `from` 이후 첫 빈 칸을 찾아 0/1을 시도하며 재귀한다. 빈 칸이 없으면 완성 해 하나.
    private func search(from: Int, found: inout Int, limit: Int) {
        var i = from
        while i < grid.count, grid[i] != -1 { i += 1 }
        guard i < grid.count else { found += 1; return }

        for value in Int8(0)...1 {
            grid[i] = value
            if isLocallyValid(at: i) {
                search(from: i + 1, found: &found, limit: limit)
                if found >= limit { grid[i] = -1; return }
            }
        }
        grid[i] = -1  // 백트래킹: 복원
    }

    // MARK: 국소 검증

    /// 방금 `i`에 값을 놓은 직후, 그 칸이 지나는 행·열에서만 규칙 위반이 없는지 확인한다.
    /// (이전 칸들은 놓을 때 이미 검사됐고, 주어진 칸들끼리는 탐색 전에 검사했다.)
    private func isLocallyValid(at i: Int) -> Bool {
        let r = i / size, c = i % size, v = grid[i]

        // 3연속 — i를 포함하는 가로/세로 3칸 창만 본다.
        if tripleThrough(r: r, c: c, value: v, horizontal: true) { return false }
        if tripleThrough(r: r, c: c, value: v, horizontal: false) { return false }

        // 개수 초과 — 한 값이 절반을 넘으면 완성 불가.
        var zeros = 0, ones = 0
        for cc in 0..<size {
            let x = grid[r * size + cc]
            if x == 0 { zeros += 1 } else if x == 1 { ones += 1 }
        }
        if zeros > half || ones > half { return false }
        zeros = 0; ones = 0
        for rr in 0..<size {
            let x = grid[rr * size + c]
            if x == 0 { zeros += 1 } else if x == 1 { ones += 1 }
        }
        if zeros > half || ones > half { return false }

        // 인접 제약 — i에 걸린 것 중 파트너가 채워진 것만.
        for constraint in constraints[i] {
            let p = grid[constraint.partner]
            guard p != -1 else { continue }
            if constraint.equal ? (p != v) : (p == v) { return false }
        }

        // 완성 줄 중복 — i가 행/열을 막 완성시켰다면 같은 줄이 또 있는지.
        if rowComplete(r), duplicateRow(r) { return false }
        if columnComplete(c), duplicateColumn(c) { return false }

        return true
    }

    /// (r,c)의 value가 같은 줄 3연속을 만드는가 (i를 포함하는 세 창 중 하나라도).
    private func tripleThrough(r: Int, c: Int, value: Int8, horizontal: Bool) -> Bool {
        let idx = horizontal ? c : r
        func at(_ k: Int) -> Int8 {
            guard k >= 0, k < size else { return -2 }
            return horizontal ? grid[r * size + k] : grid[k * size + c]
        }
        if at(idx - 2) == value, at(idx - 1) == value { return true }
        if at(idx - 1) == value, at(idx + 1) == value { return true }
        if at(idx + 1) == value, at(idx + 2) == value { return true }
        return false
    }

    private func rowComplete(_ r: Int) -> Bool {
        for c in 0..<size where grid[r * size + c] == -1 { return false }
        return true
    }
    private func columnComplete(_ c: Int) -> Bool {
        for r in 0..<size where grid[r * size + c] == -1 { return false }
        return true
    }

    /// r과 내용이 같은 다른 완성된 행이 있는가.
    private func duplicateRow(_ r: Int) -> Bool {
        for other in 0..<size where other != r {
            var same = true
            for c in 0..<size {
                if grid[other * size + c] == -1 { same = false; break }
                if grid[other * size + c] != grid[r * size + c] { same = false; break }
            }
            if same { return true }
        }
        return false
    }
    private func duplicateColumn(_ c: Int) -> Bool {
        for other in 0..<size where other != c {
            var same = true
            for r in 0..<size {
                if grid[r * size + other] == -1 { same = false; break }
                if grid[r * size + other] != grid[r * size + c] { same = false; break }
            }
            if same { return true }
        }
        return false
    }
}
