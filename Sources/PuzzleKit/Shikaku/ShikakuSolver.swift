/// 시카쿠 솔버. 각 단서를 덮는 직사각형을 골라 보드를 빈틈·겹침 없이 분할하는
/// 조합을 백트래킹으로 센다.
///
/// 단서마다 "그 단서 하나만 포함하면서 넓이가 일치하는" 후보 직사각형을 미리
/// 나열한 뒤, **항상 첫 빈 칸을 골라 그 칸을 덮는 후보만** 시도한다(first-empty-cell).
/// 빈틈이 생기는 분기를 즉시 차단하므로, 단서 순서대로 채우다 잎에서야 빈틈을
/// 발견하던 방식보다 큰 보드(8×8)에서 백트래킹이 급감한다.
///
/// 정확성: 후보 직사각형은 단서를 정확히 1개만 포함하므로, 한 직사각형은 정확히
/// 한 단서에 속한다. 모든 칸이 겹침 없이 덮이면(= 첫 빈 칸이 없으면) 칸 수와 넓이
/// 합이 같다는 사실상 모든 단서가 한 번씩 배치된 상태 — 별도 "전 단서 배치" 검증이
/// 필요 없다. 같은 단서를 두 번 쓰면 그 단서 칸이 이미 덮여 겹침 검사에 걸린다.
public struct ShikakuSolver: PuzzleSolver {
    public init() {}

    public func solutionCount(_ board: ShikakuBoard, limit: Int) -> Int {
        let size = board.size
        let candidates = board.clues.map { candidateRects(for: $0, in: board) }

        // 후보가 하나도 없는 단서가 있으면 해가 없다
        if candidates.contains(where: \.isEmpty) { return 0 }

        // 칸 → 그 칸을 덮는 모든 후보 직사각형 (first-empty-cell 탐색용 역인덱스)
        var cellCandidates = [[[ShikakuBoard.Rect]]](
            repeating: [[ShikakuBoard.Rect]](repeating: [], count: size), count: size
        )
        for rects in candidates {
            for rect in rects {
                for pos in rect.positions { cellCandidates[pos.row][pos.col].append(rect) }
            }
        }

        var covered = [[Bool]](repeating: [Bool](repeating: false, count: size), count: size)
        var found = 0
        place(cellCandidates: cellCandidates, covered: &covered, size: size, found: &found, limit: limit)
        return found
    }

    private func place(
        cellCandidates: [[[ShikakuBoard.Rect]]],
        covered: inout [[Bool]],
        size: Int,
        found: inout Int,
        limit: Int
    ) {
        guard found < limit else { return }

        guard let (r, c) = firstUncovered(covered, size: size) else {
            // 빈 칸이 없다 = 빈틈·겹침 없이 전부 덮였다 → 유효 해
            found += 1
            return
        }

        // 첫 빈 칸을 덮는 후보만 시도한다 — 이 칸은 반드시 채워져야 하므로.
        for rect in cellCandidates[r][c] {
            guard !overlapsCovered(rect, covered) else { continue }
            setCovered(rect, &covered, to: true)
            place(cellCandidates: cellCandidates, covered: &covered, size: size, found: &found, limit: limit)
            setCovered(rect, &covered, to: false)
            if found >= limit { return }
        }
    }

    /// 좌상단 우선으로 아직 덮이지 않은 첫 칸. 없으면 nil(완전 분할).
    private func firstUncovered(_ covered: [[Bool]], size: Int) -> (Int, Int)? {
        for r in 0..<size {
            for c in 0..<size where !covered[r][c] { return (r, c) }
        }
        return nil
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
}
