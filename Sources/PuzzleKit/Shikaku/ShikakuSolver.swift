/// 시카쿠 솔버. 각 단서를 덮는 직사각형을 골라 보드를 빈틈·겹침 없이 분할하는
/// 조합을 백트래킹으로 센다.
///
/// 단서마다 "그 단서 하나만 포함하면서 넓이가 일치하는" 후보 직사각형을 미리
/// 나열한 뒤, 단서 순서대로 후보를 배치한다. 모든 칸이 정확히 한 번 덮이면 해 1개.
public struct ShikakuSolver: PuzzleSolver {
    public init() {}

    public func solutionCount(_ board: ShikakuBoard, limit: Int) -> Int {
        let size = board.size
        let candidates = board.clues.map { candidateRects(for: $0, in: board) }

        // 후보가 하나도 없는 단서가 있으면 해가 없다
        if candidates.contains(where: \.isEmpty) { return 0 }

        var covered = [[Bool]](repeating: [Bool](repeating: false, count: size), count: size)
        var found = 0
        place(clueIndex: 0, candidates: candidates, covered: &covered, size: size, found: &found, limit: limit)
        return found
    }

    private func place(
        clueIndex: Int,
        candidates: [[ShikakuBoard.Rect]],
        covered: inout [[Bool]],
        size: Int,
        found: inout Int,
        limit: Int
    ) {
        guard found < limit else { return }

        guard clueIndex < candidates.count else {
            // 모든 단서 배치 완료 — 빈틈이 없으면 (겹침은 배치 때 막았으므로) 유효 해
            if isFullyCovered(covered, size: size) { found += 1 }
            return
        }

        for rect in candidates[clueIndex] {
            guard !overlapsCovered(rect, covered) else { continue }
            setCovered(rect, &covered, to: true)
            place(clueIndex: clueIndex + 1, candidates: candidates, covered: &covered, size: size, found: &found, limit: limit)
            setCovered(rect, &covered, to: false)
            if found >= limit { return }
        }
    }

    /// 단서를 정확히 1개(자기 자신)만 포함하고 넓이가 일치하는 모든 직사각형.
    private func candidateRects(for clue: ShikakuBoard.Clue, in board: ShikakuBoard) -> [ShikakuBoard.Rect] {
        let size = board.size
        let area = clue.area
        var result = [ShikakuBoard.Rect]()

        // area = width * height 인 모든 (w, h) 쌍
        for width in 1...area where area % width == 0 {
            let height = area / width
            guard width <= size, height <= size else { continue }

            // 이 크기의 직사각형이 단서 칸을 덮는 모든 위치
            let r = clue.position.row
            let c = clue.position.col
            for top in max(0, r - height + 1)...min(r, size - height) {
                for left in max(0, c - width + 1)...min(c, size - width) {
                    let rect = ShikakuBoard.Rect(
                        from: GridPosition(row: top, col: left),
                        to: GridPosition(row: top + height - 1, col: left + width - 1)
                    )
                    // 단서를 정확히 하나만 포함해야 한다
                    if board.clues.count(where: { rect.contains($0.position) }) == 1 {
                        result.append(rect)
                    }
                }
            }
        }
        return result
    }

    private func overlapsCovered(_ rect: ShikakuBoard.Rect, _ covered: [[Bool]]) -> Bool {
        for position in rect.positions where covered[position.row][position.col] {
            return true
        }
        return false
    }

    private func setCovered(_ rect: ShikakuBoard.Rect, _ covered: inout [[Bool]], to value: Bool) {
        for position in rect.positions {
            covered[position.row][position.col] = value
        }
    }

    private func isFullyCovered(_ covered: [[Bool]], size: Int) -> Bool {
        for row in 0..<size where covered[row].contains(false) {
            return false
        }
        return true
    }
}
