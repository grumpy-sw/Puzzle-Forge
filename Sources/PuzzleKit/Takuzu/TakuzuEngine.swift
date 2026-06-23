/// 타쿠즈 규칙:
/// 1. 모든 칸은 0 또는 1
/// 2. 같은 숫자 3개 연속 금지 (가로/세로)
/// 3. 각 행/열에서 0과 1의 개수가 같다
/// 4. 동일한 행 금지, 동일한 열 금지
/// 5. (변형) 인접 제약: = 두 칸 동일, × 두 칸 상이
public struct TakuzuEngine: PuzzleEngine {
    public init() {}

    public func apply(_ move: TakuzuBoard.Move, to board: TakuzuBoard) -> TakuzuBoard {
        switch move {
        case let .cycle(position):
            // 주어진 칸은 바꿀 수 없다 — 보드를 그대로 돌려준다
            guard !board.isGiven(position) else { return board }
            var board = board
            board[position] = board[position].next
            return board
        }
    }

    public func isComplete(_ board: TakuzuBoard) -> Bool {
        let lines = board.rows + board.columns

        for line in lines {
            guard isLineValid(line) else { return false }
        }
        guard hasUniqueLines(board.rows) && hasUniqueLines(board.columns) else { return false }
        return board.constraints.allSatisfy { isSatisfied($0, in: board) }
    }

    /// 현재 규칙을 위반 중인 칸들. UI가 부드럽게 강조하는 용도로만 쓴다.
    /// 채워지지 않은 라인의 개수 불균형은 위반으로 치지 않는다 — 아직 진행 중이므로.
    public func conflictPositions(in board: TakuzuBoard) -> Set<GridPosition> {
        var conflicts = Set<GridPosition>()

        for (row, line) in board.rows.enumerated() {
            for col in tripleIndices(in: line) {
                conflicts.insert(GridPosition(row: row, col: col))
            }
            if isOvercounted(line) {
                for col in 0..<board.size {
                    conflicts.insert(GridPosition(row: row, col: col))
                }
            }
        }
        for (col, line) in board.columns.enumerated() {
            for row in tripleIndices(in: line) {
                conflicts.insert(GridPosition(row: row, col: col))
            }
            if isOvercounted(line) {
                for row in 0..<board.size {
                    conflicts.insert(GridPosition(row: row, col: col))
                }
            }
        }
        // 양쪽이 다 채워진 제약만 판정한다 — 한쪽이 비었으면 아직 진행 중
        for constraint in board.constraints {
            let a = board[constraint.a]
            let b = board[constraint.b]
            guard a != .empty, b != .empty else { continue }
            if !isSatisfied(constraint, in: board) {
                conflicts.insert(constraint.a)
                conflicts.insert(constraint.b)
            }
        }

        // 규칙 4: 같은 행/열 금지. 완성된 줄끼리 똑같으면 위반 — 표시해주지 않으면
        // 보드가 꽉 차 보이는데 조용히 미완성 처리돼 "맞는 답이 거부됐다"처럼 느껴진다.
        markDuplicateCompleteLines(board.rows) { r, c in GridPosition(row: r, col: c) }
            .forEach { conflicts.insert($0) }
        markDuplicateCompleteLines(board.columns) { c, r in GridPosition(row: r, col: c) }
            .forEach { conflicts.insert($0) }

        return conflicts
    }

    /// 서로 같은 완성된 줄(행 또는 열)에 속한 칸들. `position(lineIndex, offset)`로 좌표를 만든다.
    /// 미완성(빈 칸 포함) 줄은 아직 진행 중이라 비교에서 제외한다.
    private func markDuplicateCompleteLines(
        _ lines: [[TakuzuBoard.Cell]],
        position: (Int, Int) -> GridPosition
    ) -> Set<GridPosition> {
        var byContent = [[TakuzuBoard.Cell]: [Int]]()
        for (index, line) in lines.enumerated() where !line.contains(.empty) {
            byContent[line, default: []].append(index)
        }
        var result = Set<GridPosition>()
        for (line, indices) in byContent where indices.count > 1 {
            for index in indices {
                for offset in line.indices {
                    result.insert(position(index, offset))
                }
            }
        }
        return result
    }

    // MARK: - 제약 검사

    private func isSatisfied(_ constraint: TakuzuBoard.Constraint, in board: TakuzuBoard) -> Bool {
        let a = board[constraint.a]
        let b = board[constraint.b]
        guard a != .empty, b != .empty else { return false }
        switch constraint.kind {
        case .equal: return a == b
        case .different: return a != b
        }
    }

    // MARK: - 라인 검사

    private func isLineValid(_ line: [TakuzuBoard.Cell]) -> Bool {
        guard !line.contains(.empty) else { return false }
        let zeros = line.count { $0 == .zero }
        guard zeros == line.count / 2 else { return false }
        return tripleIndices(in: line).isEmpty
    }

    /// 3개 이상 연속된 같은 숫자에 속한 인덱스들
    private func tripleIndices(in line: [TakuzuBoard.Cell]) -> Set<Int> {
        var result = Set<Int>()
        for start in 0...(line.count - 3) {
            let value = line[start]
            guard value != .empty else { continue }
            if line[start + 1] == value && line[start + 2] == value {
                result.formUnion(start...(start + 2))
            }
        }
        return result
    }

    /// 한 숫자가 라인의 절반을 초과해 채워졌는지 (미완성 라인도 확정적 위반)
    private func isOvercounted(_ line: [TakuzuBoard.Cell]) -> Bool {
        let half = line.count / 2
        return line.count { $0 == .zero } > half || line.count { $0 == .one } > half
    }

    private func hasUniqueLines(_ lines: [[TakuzuBoard.Cell]]) -> Bool {
        var seen = Set<[TakuzuBoard.Cell]>()
        for line in lines {
            if !seen.insert(line).inserted { return false }
        }
        return true
    }
}

extension TakuzuBoard.Cell: Hashable {}
