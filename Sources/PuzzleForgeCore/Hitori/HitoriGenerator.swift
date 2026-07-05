import PuzzleKit

/// Hitori 생성기 (mask-first).
///
/// ① **칠하기 마스크**를 먼저 만든다 — 비인접·흰 칸 연결을 지키며 목표 밀도까지 무작위로 칠한 뒤,
///    "자유롭게 더 칠할 수 있는 흰 칸"(칠한 칸에 비인접 + 관절점 아님)이 없어질 때까지 **포화**시킨다.
///    그런 흰 칸이 하나라도 남으면 숫자와 무관하게 그 칸을 추가로 칠한 두 번째 해가 존재하므로
///    (칠해도 중복은 안 생기고, 비인접·연결도 유지) 포화는 유일해의 필요조건이다.
/// ② **흰 칸 숫자**를 행·열 중복 없이 채운다(라틴 부분 채우기 백트래킹).
/// ③ **칠한 칸 숫자**는 같은 행/열 흰 칸의 숫자를 복제한다 — 중복이 없는 칠한 칸은 "그냥 흰 칸으로
///    두는" 대안 해를 만들므로 반드시 중복시킨다. 행·열 양쪽 모두와 중복되는 값을 우선한다(강한 강제).
/// ④ 솔버로 유일해 확인 → 아니면 다른 시드로 재시도.
///
/// 난이도의 1차 축은 보드 크기다(사용자 확정 사다리 4·5·6·7·8). `shadedFraction`은 초기 목표
/// 밀도 노브 — 포화가 밀도를 더 끌어올릴 수 있어 하한에 가깝다.
public struct HitoriGenerator: PuzzleGenerator {
    private let solver = HitoriSolver()
    public let size: Int
    private let shadedFraction: Double
    private let maxAttempts: Int

    public init(size: Int = 5, shadedFraction: Double = 0.24, maxAttempts: Int = 400) {
        self.size = size
        self.shadedFraction = shadedFraction
        self.maxAttempts = maxAttempts
    }

    public func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> HitoriBoard {
        var fallback: HitoriBoard?
        for _ in 0..<maxAttempts {
            guard let board = attempt(using: &rng) else { continue }
            fallback = board
            if solver.hasUniqueSolution(board) { return board }
        }
        return fallback ?? HitoriPuzzles.sample
    }

    // MARK: - 한 번의 시도

    private func attempt(using rng: inout SeededGenerator) -> HitoriBoard? {
        guard let shaded = buildShadedMask(using: &rng) else { return nil }
        guard var numbers = fillWhiteNumbers(shaded: shaded, using: &rng) else { return nil }
        fillShadedNumbers(&numbers, shaded: shaded, using: &rng)
        return HitoriBoard(size: size, numbers: numbers)
    }

    // MARK: - ① 칠하기 마스크 (비인접 + 흰 칸 연결 + 포화)

    private func buildShadedMask(using rng: inout SeededGenerator) -> [Bool]? {
        let n = size, total = n * n
        var shaded = [Bool](repeating: false, count: total)
        var shadedCount = 0
        let target = Int((Double(total) * shadedFraction).rounded())

        // 목표 밀도까지 무작위로 칠한다.
        for cell in (0..<total).shuffled(using: &rng) {
            if shadedCount >= target { break }
            if canShade(cell, shaded: shaded) { shaded[cell] = true; shadedCount += 1 }
        }

        // 포화: 자유롭게 칠할 수 있는 흰 칸이 없어질 때까지 추가로 칠한다.
        // (그런 칸이 남으면 유일해가 불가능하다 — 그 칸을 칠한 두 번째 해가 항상 존재.)
        while true {
            var freeCells = [Int]()
            for cell in 0..<total where !shaded[cell] && canShade(cell, shaded: shaded) {
                freeCells.append(cell)
            }
            guard !freeCells.isEmpty else { break }
            let pick = freeCells[Int.random(in: 0..<freeCells.count, using: &rng)]
            shaded[pick] = true
            shadedCount += 1
        }

        // 보드 전부가 칠해지거나 흰 칸이 없는 퇴화는 거른다.
        return shadedCount < total ? shaded : nil
    }

    /// 이 칸을 칠해도 되는가 — 칠한 칸과 비인접이고, 남은 흰 칸이 연결을 유지한다.
    private func canShade(_ cell: Int, shaded: [Bool]) -> Bool {
        for nb in neighbors(cell) where shaded[nb] { return false }
        return whitesConnectedWithout(cell, shaded: shaded)
    }

    /// `extra`를 추가로 칠했다고 가정할 때 흰 칸이 하나로 연결되는가.
    private func whitesConnectedWithout(_ extra: Int, shaded: [Bool]) -> Bool {
        let total = size * size
        var start = -1
        var whiteCount = 0
        for cell in 0..<total where !shaded[cell] && cell != extra {
            whiteCount += 1
            if start < 0 { start = cell }
        }
        if whiteCount == 0 { return false }

        var visited = [Bool](repeating: false, count: total)
        visited[start] = true
        var stack = [start]
        var reached = 1
        while let cell = stack.popLast() {
            for nb in neighbors(cell) where !visited[nb] && !shaded[nb] && nb != extra {
                visited[nb] = true
                reached += 1
                stack.append(nb)
            }
        }
        return reached == whiteCount
    }

    // MARK: - ② 흰 칸 숫자 (행·열 중복 없음)

    private func fillWhiteNumbers(shaded: [Bool], using rng: inout SeededGenerator) -> [[Int]]? {
        let n = size
        var numbers = [[Int]](repeating: [Int](repeating: 0, count: n), count: n)
        var rowUsed = [Int](repeating: 0, count: n)  // 비트마스크 (값 1..n → 비트 0..n-1)
        var colUsed = [Int](repeating: 0, count: n)

        var whiteCells = [Int]()
        for cell in 0..<n * n where !shaded[cell] { whiteCells.append(cell) }

        func recurse(_ idx: Int) -> Bool {
            if idx == whiteCells.count { return true }
            let cell = whiteCells[idx]
            let r = cell / n, c = cell % n
            for value in (1...n).shuffled(using: &rng) {
                let bit = 1 << (value - 1)
                guard rowUsed[r] & bit == 0, colUsed[c] & bit == 0 else { continue }
                numbers[r][c] = value
                rowUsed[r] |= bit; colUsed[c] |= bit
                if recurse(idx + 1) { return true }
                rowUsed[r] &= ~bit; colUsed[c] &= ~bit
                numbers[r][c] = 0
            }
            return false
        }

        return recurse(0) ? numbers : nil
    }

    // MARK: - ③ 칠한 칸 숫자 (행/열 흰 칸과 중복 강제)

    private func fillShadedNumbers(_ numbers: inout [[Int]], shaded: [Bool], using rng: inout SeededGenerator) {
        let n = size
        for cell in 0..<n * n where shaded[cell] {
            let r = cell / n, c = cell % n
            var rowValues = Set<Int>()
            var colValues = Set<Int>()
            for c2 in 0..<n where !shaded[r * n + c2] { rowValues.insert(numbers[r][c2]) }
            for r2 in 0..<n where !shaded[r2 * n + c] { colValues.insert(numbers[r2][c]) }
            // 행·열 양쪽 흰 칸과 동시에 중복되는 값을 우선(가장 강한 강제),
            // 없으면 한쪽과 중복되는 값. (칠한 칸의 상하좌우는 항상 흰 칸이라 후보는 비지 않는다.)
            let both = rowValues.intersection(colValues).sorted()
            let either = rowValues.union(colValues).sorted()
            let pool = both.isEmpty ? either : both
            numbers[r][c] = pool[Int.random(in: 0..<pool.count, using: &rng)]
        }
    }

    // MARK: - 헬퍼

    private func neighbors(_ cell: Int) -> [Int] {
        let n = size, r = cell / n, c = cell % n
        var result = [Int]()
        if r > 0 { result.append(cell - n) }
        if r < n - 1 { result.append(cell + n) }
        if c > 0 { result.append(cell - 1) }
        if c < n - 1 { result.append(cell + 1) }
        return result
    }
}
