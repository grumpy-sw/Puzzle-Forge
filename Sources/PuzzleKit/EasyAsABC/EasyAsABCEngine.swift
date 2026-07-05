/// Easy as ABC 규칙:
/// 1. 각 행에 K개 글자(A‥)가 정확히 한 번씩, 나머지 N−K칸은 빈칸.
/// 2. 각 열도 마찬가지.
/// 3. 가장자리 단서 = 그 변에서 처음 보이는(빈칸을 건너뛴 첫) 글자와 일치.
public struct EasyAsABCEngine: PuzzleEngine {
    public init() {}

    public func apply(_ move: EasyAsABCBoard.Move, to board: EasyAsABCBoard) -> EasyAsABCBoard {
        switch move {
        case let .place(position, letter):
            guard board.contains(position) else { return board }
            // 범위를 벗어난 글자는 무시한다 — 실수를 벌하지 않는다(보드 그대로).
            if let letter, !(0..<board.letters).contains(letter) { return board }
            var board = board
            board[position] = letter.map { .letter($0) } ?? .empty
            return board
        }
    }

    public func isComplete(_ board: EasyAsABCBoard) -> Bool {
        let n = board.size, k = board.letters

        // 규칙 1·2: 모든 행/열이 "글자 1회씩 + 나머지 빈칸"
        for r in 0..<n {
            guard isLineComplete(board.cells[r], letters: k) else { return false }
        }
        for c in 0..<n {
            let column = (0..<n).map { board.cells[$0][c] }
            guard isLineComplete(column, letters: k) else { return false }
        }

        // 규칙 3: 가장자리 단서 = 첫 글자
        return edgeCluesSatisfied(board)
    }

    /// 확정적으로 규칙을 위반 중인 칸들. UI가 부드럽게 강조하는 용도로만 쓴다.
    /// 아직 안 채운 칸은 위반이 아니라 "진행 중"이므로, 확정된 위반만 표시한다.
    public func conflictPositions(in board: EasyAsABCBoard) -> Set<GridPosition> {
        let n = board.size
        var conflicts = Set<GridPosition>()

        // 같은 글자가 한 행/열에 둘 이상 — 확정 위반.
        for r in 0..<n {
            duplicatePositions(in: (0..<n).map { board.cells[r][$0] })
                .forEach { conflicts.insert(GridPosition(row: r, col: $0)) }
        }
        for c in 0..<n {
            duplicatePositions(in: (0..<n).map { board.cells[$0][c] })
                .forEach { conflicts.insert(GridPosition(row: $0, col: c)) }
        }

        // 가장자리 단서와 첫 글자가 어긋남 — "첫 보이는 글자"가 더는 바뀔 수 없을 때만 확정 위반이다:
        // (a) 그 글자가 가장자리 바로 옆 칸이거나, (b) 라인에 K개 글자가 모두 놓여 빈칸이 최종일 때.
        // 앞쪽에 빈칸이 남아 있으면 나중에 단서 글자가 놓여 해소될 수 있으므로 위반이 아니다.
        for (index, clue) in board.left.enumerated() {
            if let clue, let pos = confirmedFirstVisible(row: index, in: board, reversed: false),
               board.letter(at: pos) != clue { conflicts.insert(pos) }
        }
        for (index, clue) in board.right.enumerated() {
            if let clue, let pos = confirmedFirstVisible(row: index, in: board, reversed: true),
               board.letter(at: pos) != clue { conflicts.insert(pos) }
        }
        for (index, clue) in board.top.enumerated() {
            if let clue, let pos = confirmedFirstVisible(col: index, in: board, reversed: false),
               board.letter(at: pos) != clue { conflicts.insert(pos) }
        }
        for (index, clue) in board.bottom.enumerated() {
            if let clue, let pos = confirmedFirstVisible(col: index, in: board, reversed: true),
               board.letter(at: pos) != clue { conflicts.insert(pos) }
        }

        return conflicts
    }

    // MARK: - 라인 검사

    /// 라인이 완성 규칙을 만족하는가: 0‥(letters−1)이 정확히 한 번씩, 나머지는 빈칸.
    private func isLineComplete(_ line: [EasyAsABCBoard.Cell], letters: Int) -> Bool {
        var counts = [Int](repeating: 0, count: letters)
        for cell in line {
            if case let .letter(value) = cell {
                guard (0..<letters).contains(value) else { return false }
                counts[value] += 1
            }
        }
        return counts.allSatisfy { $0 == 1 }
    }

    /// 같은 글자가 둘 이상 나타나는 칸들의 열(또는 행) 오프셋.
    private func duplicatePositions(in line: [EasyAsABCBoard.Cell]) -> [Int] {
        var byLetter = [Int: [Int]]()
        for (offset, cell) in line.enumerated() {
            if case let .letter(value) = cell { byLetter[value, default: []].append(offset) }
        }
        return byLetter.values.filter { $0.count > 1 }.flatMap { $0 }
    }

    // MARK: - 가장자리 단서

    private func edgeCluesSatisfied(_ board: EasyAsABCBoard) -> Bool {
        for (index, clue) in board.left.enumerated() where clue != nil {
            guard let pos = firstVisible(row: index, in: board, reversed: false),
                  board.letter(at: pos) == clue else { return false }
        }
        for (index, clue) in board.right.enumerated() where clue != nil {
            guard let pos = firstVisible(row: index, in: board, reversed: true),
                  board.letter(at: pos) == clue else { return false }
        }
        for (index, clue) in board.top.enumerated() where clue != nil {
            guard let pos = firstVisible(col: index, in: board, reversed: false),
                  board.letter(at: pos) == clue else { return false }
        }
        for (index, clue) in board.bottom.enumerated() where clue != nil {
            guard let pos = firstVisible(col: index, in: board, reversed: true),
                  board.letter(at: pos) == clue else { return false }
        }
        return true
    }

    /// "첫 보이는 글자"가 확정된 경우에만 그 칸을 돌려준다.
    /// 확정 조건: 가장자리와 그 글자 사이에 빈칸이 없거나(바로 옆), 라인에 K개 글자가 모두 놓임.
    private func confirmedFirstVisible(row: Int, in board: EasyAsABCBoard, reversed: Bool) -> GridPosition? {
        guard let pos = firstVisible(row: row, in: board, reversed: reversed) else { return nil }
        let edgeCol = reversed ? board.size - 1 : 0
        if pos.col == edgeCol { return pos }
        let letters = (0..<board.size).count { board.letter(at: GridPosition(row: row, col: $0)) != nil }
        return letters == board.letters ? pos : nil
    }

    private func confirmedFirstVisible(col: Int, in board: EasyAsABCBoard, reversed: Bool) -> GridPosition? {
        guard let pos = firstVisible(col: col, in: board, reversed: reversed) else { return nil }
        let edgeRow = reversed ? board.size - 1 : 0
        if pos.row == edgeRow { return pos }
        let letters = (0..<board.size).count { board.letter(at: GridPosition(row: $0, col: col)) != nil }
        return letters == board.letters ? pos : nil
    }

    /// 한 행에서 처음 보이는(빈칸 건너뛴 첫) 글자 칸. reversed면 오른쪽에서.
    private func firstVisible(row: Int, in board: EasyAsABCBoard, reversed: Bool) -> GridPosition? {
        let columns = reversed ? Array((0..<board.size).reversed()) : Array(0..<board.size)
        for c in columns where board.letter(at: GridPosition(row: row, col: c)) != nil {
            return GridPosition(row: row, col: c)
        }
        return nil
    }

    /// 한 열에서 처음 보이는 글자 칸. reversed면 아래에서.
    private func firstVisible(col: Int, in board: EasyAsABCBoard, reversed: Bool) -> GridPosition? {
        let rows = reversed ? Array((0..<board.size).reversed()) : Array(0..<board.size)
        for r in rows where board.letter(at: GridPosition(row: r, col: col)) != nil {
            return GridPosition(row: r, col: col)
        }
        return nil
    }
}
