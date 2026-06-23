import PuzzleKit

/// 하시 생성기.
///
/// ① 시드 섬에서 시작해 교차·관통 없이 새 섬을 다리로 뻗어 연결 그래프를 키운다
/// (구성상 항상 연결·유효) → ② 섬 숫자를 다리 차수에서 역산 →
/// ③ 솔버로 유일해 확인, 아니면 새 레이아웃으로 재시도.
public struct HashiGenerator: PuzzleGenerator {
    private let solver = HashiSolver()
    public let size: Int
    private let targetIslands: Int
    private let maxAttempts: Int

    public init(size: Int = 7, targetIslands: Int = 8, maxAttempts: Int = 400) {
        self.size = size
        self.targetIslands = targetIslands
        self.maxAttempts = maxAttempts
    }

    public func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> HashiBoard {
        var fallback: HashiBoard?
        for _ in 0..<maxAttempts {
            guard let board = buildLayout(using: &rng) else { continue }
            fallback = board
            if solver.hasUniqueSolution(board) {
                return board
            }
        }
        return fallback ?? HashiBoard(size: size, islands: [], bridges: [])
    }

    // MARK: - 레이아웃 생성

    private func buildLayout(using rng: inout SeededGenerator) -> HashiBoard? {
        // 순서 있는 배열로 셔플·순회 (Set 순회는 실행마다 달라 비결정적이므로 멤버십 전용)
        var islandsList = [GridPosition]()
        var islandMembership = Set<GridPosition>()
        var bridges = [HashiBoard.Bridge]()
        // 셀이 가로/세로 다리에 점유됐는지 (교차 방지)
        var hOccupied = Set<GridPosition>()
        var vOccupied = Set<GridPosition>()

        func addIsland(_ position: GridPosition) {
            islandsList.append(position)
            islandMembership.insert(position)
        }

        addIsland(GridPosition(row: Int.random(in: 0..<size, using: &rng),
                               col: Int.random(in: 0..<size, using: &rng)))

        let directions = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        var attempts = 0
        while islandsList.count < targetIslands && attempts < targetIslands * 12 {
            attempts += 1
            let from = islandsList.shuffled(using: &rng).first!
            let (dr, dc) = directions.shuffled(using: &rng).first!

            guard let target = reachableNewCell(from: from, dr: dr, dc: dc,
                                                islands: islandMembership, hOccupied: hOccupied, vOccupied: vOccupied,
                                                using: &rng) else {
                continue
            }
            let (a, b) = normalized(from, target)
            let inner = innerPositions(a, b)

            let count = Int.random(in: 1...2, using: &rng)
            guard degree(of: from, bridges: bridges) + count <= 8 else { continue }

            addIsland(target)
            bridges.append(HashiBoard.Bridge(a: a, b: b, count: count))
            let horizontal = a.row == b.row
            for cell in inner { _ = horizontal ? hOccupied.insert(cell) : vOccupied.insert(cell) }
        }

        guard islandsList.count >= 2 else { return nil }

        // 약간의 추가 다리로 사이클을 만들어 제약을 강화 (유일해 확률 ↑)
        addExtraBridges(islands: islandsList, bridges: &bridges, hOccupied: &hOccupied, vOccupied: &vOccupied, using: &rng)

        // 섬 숫자 = 차수
        let islands = islandsList.map { pos in
            HashiBoard.Island(position: pos, required: degree(of: pos, bridges: bridges))
        }
        // 차수 0 섬이 있으면 무효 (구성상 없어야 하지만 방어)
        guard islands.allSatisfy({ $0.required > 0 }) else { return nil }

        return HashiBoard(size: size, islands: islands.sorted {
            $0.position.row != $1.position.row ? $0.position.row < $1.position.row : $0.position.col < $1.position.col
        })
    }

    /// from에서 (dr,dc) 방향으로 새 섬을 놓을 수 있는 셀 후보 중 하나를 무작위로.
    private func reachableNewCell(
        from: GridPosition, dr: Int, dc: Int,
        islands: Set<GridPosition>, hOccupied: Set<GridPosition>, vOccupied: Set<GridPosition>,
        using rng: inout SeededGenerator
    ) -> GridPosition? {
        var candidates = [GridPosition]()
        var step = 1
        let horizontal = dr == 0
        while true {
            let cell = GridPosition(row: from.row + dr * step, col: from.col + dc * step)
            guard cell.row >= 0, cell.row < size, cell.col >= 0, cell.col < size else { break }
            if islands.contains(cell) { break }  // 섬을 관통할 수 없다
            // 수직 다리는 가로 점유 셀을 지날 수 없고, 수평 다리는 세로 점유 셀을 지날 수 없다 (교차)
            if horizontal, vOccupied.contains(cell) { break }
            if !horizontal, hOccupied.contains(cell) { break }
            if step >= 2 { candidates.append(cell) }  // 최소 한 칸 띄운다
            step += 1
        }
        return candidates.isEmpty ? nil : candidates.randomElement(using: &rng)
    }

    private func addExtraBridges(
        islands: [GridPosition], bridges: inout [HashiBoard.Bridge],
        hOccupied: inout Set<GridPosition>, vOccupied: inout Set<GridPosition>,
        using rng: inout SeededGenerator
    ) {
        let sorted = islands.sorted {
            $0.row != $1.row ? $0.row < $1.row : $0.col < $1.col
        }
        for a in sorted {
            for b in sorted where (a.row == b.row && a.col < b.col) || (a.col == b.col && a.row < b.row) {
                guard Bool.random(using: &rng) else { continue }
                // 이미 다리가 있으면 건너뛴다 (간단화)
                if bridges.contains(where: { ($0.a == a && $0.b == b) }) { continue }
                let inner = innerPositions(a, b)
                // 사이에 섬이 없어야 한다
                if inner.contains(where: { islands.contains($0) }) { continue }
                let horizontal = a.row == b.row
                // 교차 금지
                let blocked = inner.contains { horizontal ? vOccupied.contains($0) : hOccupied.contains($0) }
                if blocked { continue }
                // 차수 상한
                guard degree(of: a, bridges: bridges) + 1 <= 8, degree(of: b, bridges: bridges) + 1 <= 8 else { continue }
                bridges.append(HashiBoard.Bridge(a: a, b: b, count: 1))
                for cell in inner { _ = horizontal ? hOccupied.insert(cell) : vOccupied.insert(cell) }
            }
        }
    }

    // MARK: - Helpers

    private func degree(of position: GridPosition, bridges: [HashiBoard.Bridge]) -> Int {
        bridges.filter { $0.a == position || $0.b == position }.reduce(0) { $0 + $1.count }
    }

    private func normalized(_ a: GridPosition, _ b: GridPosition) -> (GridPosition, GridPosition) {
        if a.row < b.row || (a.row == b.row && a.col < b.col) { return (a, b) }
        return (b, a)
    }

    private func innerPositions(_ a: GridPosition, _ b: GridPosition) -> [GridPosition] {
        if a.row == b.row {
            return (min(a.col, b.col) + 1 ..< max(a.col, b.col)).map { GridPosition(row: a.row, col: $0) }
        } else {
            return (min(a.row, b.row) + 1 ..< max(a.row, b.row)).map { GridPosition(row: $0, col: a.col) }
        }
    }
}
