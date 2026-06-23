import PuzzleKit

/// 시카쿠 생성기.
///
/// ① 보드를 직사각형으로 랜덤 분할(항상 빈틈·겹침 없이 채워진다) →
/// ② 각 조각에 넓이 단서를 박는다 → ③ 솔버로 유일해 확인, 아니면 재시도.
/// 분할 자체가 유효 해이므로 "풀 수 있음"은 보장되고, 유일성만 재시도로 맞춘다.
public struct ShikakuGenerator: PuzzleGenerator {
    private let solver = ShikakuSolver()
    public let size: Int
    private let maxAttempts: Int

    public init(size: Int = 6, maxAttempts: Int = 300) {
        self.size = size
        self.maxAttempts = maxAttempts
    }

    public func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> ShikakuBoard {
        let maxDim = maxDimension(for: difficulty)
        var fallback: ShikakuBoard?

        for _ in 0..<maxAttempts {
            // 1×1 조각이 강제되는 분할은 nil — UI가 1칸 직사각형을 그릴 수 없으므로 건너뛴다.
            guard let rects = randomTiling(maxDim: maxDim, using: &rng) else { continue }
            let clues = rects.map { rect -> ShikakuBoard.Clue in
                let cell = randomCell(in: rect, using: &rng)
                return ShikakuBoard.Clue(position: cell, area: rect.width * rect.height)
            }
            let board = ShikakuBoard(size: size, clues: clues)
            fallback = board
            if solver.hasUniqueSolution(board) {
                return board
            }
        }
        // 재시도 소진 — 풀 수는 있는 마지막 보드를 돌려준다 (호출 측에서 유일성 재확인 권장)
        return fallback ?? ShikakuBoard(size: size, clues: [])
    }

    /// 난이도가 클수록 조각을 작게 제한해 단서가 많아진다.
    private func maxDimension(for difficulty: Difficulty) -> Int {
        switch difficulty {
        case .easy: size
        case .medium: 4
        case .hard: 3
        }
    }

    /// 좌상단 우선 그리디 분할. 모든 조각은 넓이 ≥ 2(1×1 금지). 어떤 칸이 고립된
    /// 1×1로만 채워질 수 있으면(오른쪽·아래가 모두 막힘) 분할을 포기하고 nil을 돌려준다 —
    /// 호출 측이 다른 시드로 재시도한다.
    private func randomTiling(maxDim: Int, using rng: inout SeededGenerator) -> [ShikakuBoard.Rect]? {
        var covered = [[Bool]](repeating: [Bool](repeating: false, count: size), count: size)
        var rects = [ShikakuBoard.Rect]()

        while let (r, c) = firstUncovered(covered) {
            // 오른쪽으로 연속해서 비어 있는 최대 너비
            var maxW = 0
            while c + maxW < size, !covered[r][c + maxW], maxW < maxDim { maxW += 1 }
            var width = Int.random(in: 1...maxW, using: &rng)

            // 그 너비를 유지한 채 아래로 내려갈 수 있는 최대 높이
            func maxHeight(forWidth w: Int) -> Int {
                var h = 0
                rowLoop: while r + h < size, h < maxDim {
                    for cc in c..<c + w where covered[r + h][cc] { break rowLoop }
                    h += 1
                }
                return h
            }
            var height = Int.random(in: 1...maxHeight(forWidth: width), using: &rng)

            // 넓이 1(1×1) 금지: 한 변을 ≥2로 강제한다. 둘 다 불가하면 고립된 칸 → 포기.
            if width == 1, height == 1 {
                if maxHeight(forWidth: 1) >= 2 {
                    height = Int.random(in: 2...maxHeight(forWidth: 1), using: &rng)
                } else if maxW >= 2 {
                    width = Int.random(in: 2...maxW, using: &rng)  // height는 1, 넓이 = width ≥ 2
                } else {
                    return nil
                }
            }

            for rr in r..<r + height { for cc in c..<c + width { covered[rr][cc] = true } }
            rects.append(ShikakuBoard.Rect(
                from: GridPosition(row: r, col: c),
                to: GridPosition(row: r + height - 1, col: c + width - 1)
            ))
        }
        return rects
    }

    private func firstUncovered(_ covered: [[Bool]]) -> (Int, Int)? {
        for r in 0..<size {
            for c in 0..<size where !covered[r][c] { return (r, c) }
        }
        return nil
    }

    private func randomCell(in rect: ShikakuBoard.Rect, using rng: inout SeededGenerator) -> GridPosition {
        let row = Int.random(in: rect.row..<rect.row + rect.height, using: &rng)
        let col = Int.random(in: rect.col..<rect.col + rect.width, using: &rng)
        return GridPosition(row: row, col: col)
    }
}
