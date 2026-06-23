/// Star Battle 규칙:
/// 1. 각 행에 별이 정확히 K개.
/// 2. 각 열에 별이 정확히 K개.
/// 3. 각 영역(케이지)에 별이 정확히 K개.
/// 4. 어떤 두 별도 8방향(대각선 포함)으로 인접하지 않는다.
///
/// 배제점(dot)은 메모일 뿐 완료 판정에 영향을 주지 않는다. 빈 칸은 위반이 아니라 "진행 중"이다.
public struct StarBattleEngine: PuzzleEngine {
    public init() {}

    public func apply(_ move: StarBattleBoard.Move, to board: StarBattleBoard) -> StarBattleBoard {
        switch move {
        case let .toggle(position):
            guard board.contains(position) else { return board }
            var board = board
            board[position] = board[position].next
            return board
        }
    }

    public func isComplete(_ board: StarBattleBoard) -> Bool {
        let n = board.size, k = board.stars

        var rowCount = [Int](repeating: 0, count: n)
        var colCount = [Int](repeating: 0, count: n)
        var regionCount = [Int](repeating: 0, count: n)
        var starPositions = [GridPosition]()

        for r in 0..<n {
            for c in 0..<n where board.marks[r][c] == .star {
                rowCount[r] += 1
                colCount[c] += 1
                regionCount[board.regions[r][c]] += 1
                starPositions.append(GridPosition(row: r, col: c))
            }
        }

        // 규칙 1·2·3: 행·열·영역마다 정확히 K개.
        guard rowCount.allSatisfy({ $0 == k }),
              colCount.allSatisfy({ $0 == k }),
              regionCount.allSatisfy({ $0 == k })
        else { return false }

        // 규칙 4: 어떤 두 별도 8방향 인접 금지.
        return !hasAdjacentStars(starPositions)
    }

    /// 확정적으로 잘못된 칸 — 화면에 빨강으로 표시할 위반만.
    /// ① 8방향으로 맞붙은 별 쌍 ② 행·열·영역에 K개를 초과한 별. (부족은 진행 중 → 제외)
    public func conflictPositions(in board: StarBattleBoard) -> Set<GridPosition> {
        let n = board.size, k = board.stars
        var conflicts = Set<GridPosition>()

        var byRow = [[GridPosition]](repeating: [], count: n)
        var byCol = [[GridPosition]](repeating: [], count: n)
        var byRegion = [[GridPosition]](repeating: [], count: n)
        var stars = [GridPosition]()

        for r in 0..<n {
            for c in 0..<n where board.marks[r][c] == .star {
                let pos = GridPosition(row: r, col: c)
                byRow[r].append(pos)
                byCol[c].append(pos)
                byRegion[board.regions[r][c]].append(pos)
                stars.append(pos)
            }
        }

        // ① 인접한 별 쌍은 양쪽 모두 확정 위반.
        for i in 0..<stars.count {
            for j in (i + 1)..<stars.count where areAdjacent(stars[i], stars[j]) {
                conflicts.insert(stars[i])
                conflicts.insert(stars[j])
            }
        }

        // ② 초과한 줄/영역의 별은 모두 확정 위반(어느 게 잉여인지 단정할 수 없으므로 전부 표시).
        for group in byRow where group.count > k { conflicts.formUnion(group) }
        for group in byCol where group.count > k { conflicts.formUnion(group) }
        for group in byRegion where group.count > k { conflicts.formUnion(group) }

        return conflicts
    }

    // MARK: - 인접 헬퍼

    private func hasAdjacentStars(_ stars: [GridPosition]) -> Bool {
        for i in 0..<stars.count {
            for j in (i + 1)..<stars.count where areAdjacent(stars[i], stars[j]) {
                return true
            }
        }
        return false
    }

    private func areAdjacent(_ a: GridPosition, _ b: GridPosition) -> Bool {
        a != b && abs(a.row - b.row) <= 1 && abs(a.col - b.col) <= 1
    }
}
