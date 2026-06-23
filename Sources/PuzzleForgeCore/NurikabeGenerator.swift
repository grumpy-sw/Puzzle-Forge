import PuzzleKit

/// 누리카베 생성기 (sea-first).
///
/// 전략: **바다를 먼저 자란다** — 한 칸에서 시작해 인접 칸으로만 확장하되(항상 연결 유지),
/// 2×2 바다 블록을 만드는 칸은 절대 추가하지 않는다. 목표 비율까지 키운 뒤, 남은(바다 아닌)
/// 칸들의 연결 성분이 곧 섬이 된다. 각 섬에 임의의 한 칸을 골라 크기 단서를 박는다.
///
/// 이렇게 하면 "바다 단일 연결"과 "2×2 금지"가 **구성상 보장**되므로 attempt는 항상 유효한
/// 누리카베 해를 돌려준다(구조 때문에 재시도할 일이 없다). 남은 건 유일해뿐 — 솔버로 확인하고
/// 아니면 다른 시드로 재시도한다. 분할 자체가 유효 해이므로 "풀 수 있음"도 보장된다.
///
/// 섬 크기 분포는 보드 크기·`seaFraction`에서 자연히 갈린다(작은/촘촘한 보드는 1칸 섬이 많고,
/// 큰 보드는 더 큰 섬이 섞인다). 유일해 필터가 단서 많은(작은 섬) 보드를 선호하는 경향이 있어
/// 낮은 티어는 단서가 촘촘한 쉬운 퍼즐이 되는데, 이는 난이도 곡선과도 맞는다.
public struct NurikabeGenerator: PuzzleGenerator {
    private let solver = NurikabeSolver()
    public let size: Int
    private let seaFraction: Double
    private let maxIslandSize: Int
    private let maxAttempts: Int

    public init(size: Int = 7, seaFraction: Double = 0.55, maxIslandSize: Int = 6, maxAttempts: Int = 400) {
        self.size = size
        self.seaFraction = seaFraction
        self.maxIslandSize = maxIslandSize
        self.maxAttempts = maxAttempts
    }

    public func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> NurikabeBoard {
        var fallback: NurikabeBoard?  // 마지막 유효 보드(항상 크기-정상). 유일해를 못 찾으면 이걸 돌려준다.
        for _ in 0..<maxAttempts {
            guard let board = attempt(using: &rng) else { continue }
            fallback = board
            if solver.hasUniqueSolution(board) { return board }
        }
        return fallback ?? NurikabePuzzles.sample
    }

    /// 한 번의 시도 — 유효한 누리카베 해(곧 단서가 박힌 보드)를 만들거나 nil.
    private func attempt(using rng: inout SeededGenerator) -> NurikabeBoard? {
        let n = size
        let total = n * n
        var isSea = [Bool](repeating: false, count: total)

        // 1) 바다를 한 칸에서 시작해 연결·무2×2로 키운다.
        let start = Int.random(in: 0..<total, using: &rng)
        isSea[start] = true
        var seaCount = 1
        let target = max(1, Int(Double(total) * seaFraction))

        while seaCount < target {
            // 현재 바다에 인접하면서 2×2를 만들지 않는 추가 가능 칸들.
            var addable = [Int]()
            for cell in 0..<total where !isSea[cell] {
                guard hasSeaNeighbor(cell, isSea: isSea, n: n) else { continue }
                guard !createsSquare(cell, isSea: isSea, n: n) else { continue }
                addable.append(cell)
            }
            if addable.isEmpty { break }
            let pick = addable[Int.random(in: 0..<addable.count, using: &rng)]
            isSea[pick] = true
            seaCount += 1
        }

        // 2) 남은 칸의 연결 성분 = 섬.
        let islands = islandComponents(isSea: isSea, n: n)
        guard !islands.isEmpty, seaCount > 0 else { return nil }
        // 비정상적으로 큰 섬은 단서 숫자가 과하게 커진다 — 거른다.
        guard islands.allSatisfy({ $0.count <= maxIslandSize }) else { return nil }

        // 3) 각 섬에 임의의 한 칸을 골라 크기 단서.
        var clues = [NurikabeBoard.Clue]()
        for island in islands {
            let seedCell = island[Int.random(in: 0..<island.count, using: &rng)]
            clues.append(.init(position: GridPosition(row: seedCell / n, col: seedCell % n), count: island.count))
        }
        return NurikabeBoard(size: n, clues: clues)
    }

    // MARK: - 헬퍼

    private func hasSeaNeighbor(_ cell: Int, isSea: [Bool], n: Int) -> Bool {
        for nb in neighbors(cell, n: n) where isSea[nb] { return true }
        return false
    }

    /// `cell`을 바다로 만들면 2×2 전부-바다 블록이 생기는가.
    private func createsSquare(_ cell: Int, isSea: [Bool], n: Int) -> Bool {
        let r = cell / n, c = cell % n
        for (tr, tc) in [(r - 1, c - 1), (r - 1, c), (r, c - 1), (r, c)] {
            guard tr >= 0, tc >= 0, tr + 1 < n, tc + 1 < n else { continue }
            let others = [tr * n + tc, tr * n + tc + 1, (tr + 1) * n + tc, (tr + 1) * n + tc + 1]
                .filter { $0 != cell }
            if others.allSatisfy({ isSea[$0] }) { return true }
        }
        return false
    }

    private func islandComponents(isSea: [Bool], n: Int) -> [[Int]] {
        let total = n * n
        var visited = [Bool](repeating: false, count: total)
        var components = [[Int]]()
        for cell in 0..<total where !isSea[cell] && !visited[cell] {
            var stack = [cell]
            var comp = [Int]()
            visited[cell] = true
            while let cur = stack.popLast() {
                comp.append(cur)
                for nb in neighbors(cur, n: n) where !isSea[nb] && !visited[nb] {
                    visited[nb] = true
                    stack.append(nb)
                }
            }
            components.append(comp)
        }
        return components
    }

    private func neighbors(_ cell: Int, n: Int) -> [Int] {
        let r = cell / n, c = cell % n
        var result = [Int]()
        if r > 0 { result.append(cell - n) }
        if r < n - 1 { result.append(cell + n) }
        if c > 0 { result.append(cell - 1) }
        if c < n - 1 { result.append(cell + 1) }
        return result
    }
}
