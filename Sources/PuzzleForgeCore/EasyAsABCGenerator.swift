import PuzzleKit

/// Easy as ABC (End View) 생성기.
///
/// ① 글자 K종을 행·열당 한 번씩 채운 **완성 격자**를 무작위로 만든다(라틴 사각형+빈칸).
/// ② 네 변의 가장자리 단서(그 방향 첫 보이는 글자)를 전부 뽑아 "전체 단서" 보드를 만든다.
/// ③ 솔버로 유일해 확인 → 단서를 무작위로 제거하며 유일해가 유지되는 동안만 줄인다.
///
/// 난이도의 1차 축은 보드 크기·글자 수다(누리카베/슬리더링크와 같은 크기 주도 정책 — 측정기 없음).
/// 보조 노브 `clueFloorFraction`은 "남길 가장자리 단서 비율 하한"으로, 쉬운 티어는 더 많이 남긴다.
public struct EasyAsABCGenerator: PuzzleGenerator {
    private let solver = EasyAsABCSolver()
    public let size: Int
    public let letters: Int
    private let clueFloorFraction: Double
    private let maxAttempts: Int

    public init(size: Int = 5, letters: Int = 3, clueFloorFraction: Double = 0.5, maxAttempts: Int = 400) {
        self.size = size
        self.letters = letters
        self.clueFloorFraction = clueFloorFraction
        self.maxAttempts = maxAttempts
    }

    public func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> EasyAsABCBoard {
        var fallback: EasyAsABCBoard?
        for _ in 0..<maxAttempts {
            guard let grid = buildFullGrid(using: &rng) else { continue }
            let full = boardWithAllClues(from: grid)
            guard solver.hasUniqueSolution(full) else { continue }
            let reduced = removeClues(from: full, using: &rng)
            fallback = reduced
            return reduced
        }
        return fallback ?? boardWithAllClues(from: buildFullGrid(using: &rng) ?? trivialGrid())
    }

    // MARK: - 완성 격자

    /// 가장자리 제약 없이 행·열당 글자 K개를 한 번씩 채운 무작위 완성 격자. -1 = 빈칸.
    private func buildFullGrid(using rng: inout SeededGenerator) -> [[Int]]? {
        let n = size, k = letters
        var grid = [[Int]](repeating: [Int](repeating: -1, count: n), count: n)
        var rowCount = [Int](repeating: 0, count: n)
        var colCount = [Int](repeating: 0, count: n)
        var rowUsed = [Int](repeating: 0, count: n)
        var colUsed = [Int](repeating: 0, count: n)

        func recurse(_ index: Int) -> Bool {
            if index == n * n { return true }
            let r = index / n, c = index % n

            // 후보: 빈칸(-1) + 이 칸에 놓을 수 있는 글자들. 무작위 순서로 시도한다.
            var candidates = [Int]()
            if (k - rowCount[r]) <= n - 1 - c && (k - colCount[c]) <= n - 1 - r {
                candidates.append(-1)
            }
            if rowCount[r] < k && colCount[c] < k {
                for letter in 0..<k where rowUsed[r] & (1 << letter) == 0 && colUsed[c] & (1 << letter) == 0 {
                    candidates.append(letter)
                }
            }
            candidates.shuffle(using: &rng)

            for value in candidates {
                grid[r][c] = value
                if value >= 0 { rowCount[r] += 1; colCount[c] += 1; rowUsed[r] |= 1 << value; colUsed[c] |= 1 << value }
                if recurse(index + 1) { return true }
                if value >= 0 { rowCount[r] -= 1; colCount[c] -= 1; rowUsed[r] &= ~(1 << value); colUsed[c] &= ~(1 << value) }
                grid[r][c] = -1
            }
            return false
        }

        return recurse(0) ? grid : nil
    }

    /// 폴백 격자(생성 실패 시 — 대각선 배치). 항상 행·열당 K개를 만족하진 않을 수 있으나
    /// 호출 경로상 거의 도달하지 않는 안전망이다.
    private func trivialGrid() -> [[Int]] {
        var grid = [[Int]](repeating: [Int](repeating: -1, count: size), count: size)
        for i in 0..<min(size, letters) { grid[i][i] = i }
        return grid
    }

    // MARK: - 가장자리 단서

    /// 완성 격자에서 네 변의 첫 보이는 글자를 모두 뽑아 전체 단서 보드를 만든다.
    private func boardWithAllClues(from grid: [[Int]]) -> EasyAsABCBoard {
        let n = grid.count
        func firstLetter(_ values: [Int]) -> Int? { values.first { $0 >= 0 } }

        var top = [Int?](repeating: nil, count: n)
        var bottom = [Int?](repeating: nil, count: n)
        var left = [Int?](repeating: nil, count: n)
        var right = [Int?](repeating: nil, count: n)

        for r in 0..<n {
            left[r] = firstLetter(grid[r])
            right[r] = firstLetter(grid[r].reversed())
        }
        for c in 0..<n {
            let column = (0..<n).map { grid[$0][c] }
            top[c] = firstLetter(column)
            bottom[c] = firstLetter(column.reversed())
        }

        return EasyAsABCBoard(size: n, letters: letters, top: top, bottom: bottom, left: left, right: right)
    }

    // MARK: - 단서 솎기

    /// 네 변의 단서를 무작위 순서로 제거하며 유일해가 유지되는 동안만 줄인다(하한 비율까지).
    private func removeClues(from board: EasyAsABCBoard, using rng: inout SeededGenerator) -> EasyAsABCBoard {
        let n = board.size
        var top = board.top, bottom = board.bottom, left = board.left, right = board.right

        // 제거 후보: (변, 인덱스) — 변 0=top,1=bottom,2=left,3=right
        var slots = [(Int, Int)]()
        for i in 0..<n {
            if top[i] != nil { slots.append((0, i)) }
            if bottom[i] != nil { slots.append((1, i)) }
            if left[i] != nil { slots.append((2, i)) }
            if right[i] != nil { slots.append((3, i)) }
        }
        let total = slots.count
        let floor = Int((clueFloorFraction * Double(4 * n)).rounded(.up))
        slots.shuffle(using: &rng)

        var remaining = total
        for (side, index) in slots {
            if remaining <= floor { break }
            // 임시 제거 후 유일해면 확정 제거.
            let removed: Int?
            switch side {
            case 0: removed = top[index]; top[index] = nil
            case 1: removed = bottom[index]; bottom[index] = nil
            case 2: removed = left[index]; left[index] = nil
            default: removed = right[index]; right[index] = nil
            }
            let trial = EasyAsABCBoard(size: n, letters: board.letters, top: top, bottom: bottom, left: left, right: right)
            if solver.hasUniqueSolution(trial) {
                remaining -= 1
            } else {
                switch side {  // 복구
                case 0: top[index] = removed
                case 1: bottom[index] = removed
                case 2: left[index] = removed
                default: right[index] = removed
                }
            }
        }

        return EasyAsABCBoard(size: n, letters: board.letters, top: top, bottom: bottom, left: left, right: right)
    }
}
