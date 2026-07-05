import PuzzleKit

/// Star Battle 생성기.
///
/// ① 행·열당 별 K개를 안 붙게 놓은 **유효한 별 배치**(정답 S)를 무작위로 만든다.
/// ② 별들을 K개씩 N그룹으로 묶고, 각 그룹의 별을 시드로 **보로노이 분할**해 N개의 연결된
///    영역을 만든다(각 영역이 정확히 K개의 별을 포함).
/// ③ **유일해 강제 정련**: 영역 분할이 S 말고 다른 해 A를 허용하면, "A에선 별이지만 S에선 빈
///    칸"인 셀을 이웃 영역으로 옮긴다 — 그 셀은 S에 0개를 기여하므로 S의 영역별 별 수는 그대로지만,
///    A는 해당 영역의 별 수가 어긋나 무효가 된다. 해가 하나가 될 때까지 반복한다.
///
/// ⚠️ **왜 정련이 필요한가 (캘리브레이션, Hashi 교훈 재확인):** 랜덤 보로노이 분할만으로는
/// 8×8 2★(수율 100%)을 빼면 유일해가 거의 안 나온다 — 9×9↑/1★/작은 보드는 제약 여유가 커
/// 별 배치가 늘 여러 개다(`rate-starbattle` 측정: 9×9 2★ 0/60). 정련이 유일해를 **생성 단계에서
/// 강제**해 전 크기·별 수에서 유일해를 만든다. 난이도의 1차 축은 보드 크기·별 수다(측정기 없음).
public struct StarBattleGenerator: PuzzleGenerator {
    private let solver = StarBattleSolver()
    public let size: Int
    public let stars: Int
    private let maxAttempts: Int
    private let maxRefineSteps: Int
    /// 행 패턴은 (size, stars)에만 의존하므로 한 번만 계산한다 — 정련 루프가 해 열거를
    /// 스텝마다 부르므로 재계산을 피한다.
    private let patterns: [Int]

    public init(size: Int = 5, stars: Int = 1, maxAttempts: Int = 400, maxRefineSteps: Int = 400) {
        self.size = size
        self.stars = stars
        self.maxAttempts = maxAttempts
        self.maxRefineSteps = maxRefineSteps
        self.patterns = Self.rowPatterns(n: size, k: stars)
    }

    public func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> StarBattleBoard {
        var fallback: StarBattleBoard?
        for _ in 0..<maxAttempts {
            guard let placement = randomPlacement(using: &rng) else { continue }
            guard let regions0 = buildRegions(stars: placement, using: &rng) else { continue }
            guard let regions = refineForUniqueness(regions0, solution: placement, using: &rng) else { continue }
            let board = StarBattleBoard(size: size, stars: stars, regions: regions)
            fallback = board
            if solver.hasUniqueSolution(board) { return board }
        }
        return fallback ?? StarBattlePuzzles.sample
    }

    // MARK: - ③ 유일해 강제 정련

    /// 영역 분할이 정답 S 외의 해를 허용하면, "A에선 별·S에선 빈 칸"인 셀을 이웃 영역으로 옮겨
    /// A를 깬다(S는 그대로 유효). 해가 1개가 될 때까지 반복. 정련 불가하면 nil(다른 시드로 재시도).
    private func refineForUniqueness(
        _ regions0: [[Int]], solution: [GridPosition], using rng: inout SeededGenerator
    ) -> [[Int]]? {
        var regions = regions0
        let sStars = Set(solution)

        for _ in 0..<maxRefineSteps {
            let sols = enumerateSolutions(regions, limit: 2)
            if sols.count <= 1 { return regions }  // 유일해(또는 0 — 방어적)
            // 정답 S와 다른 대안 해 A.
            guard let alt = sols.first(where: { Set($0) != sStars }) else { return regions }
            let altStars = Set(alt)

            // 후보: A에선 별, S에선 빈 칸. 이웃 영역으로 옮겨 A를 깬다.
            let candidates = altStars.subtracting(sStars).shuffled(using: &rng)
            var moved = false
            candidateLoop: for c in candidates {
                let r = regions[c.row][c.col]
                let neighborRegions = Set(neighbors(of: c).map { regions[$0.row][$0.col] }).subtracting([r])
                for r2 in neighborRegions.shuffled(using: &rng) where removalKeepsConnected(regions, cell: c, region: r) {
                    regions[c.row][c.col] = r2
                    moved = true
                    break candidateLoop
                }
            }
            if !moved { return nil }  // 옮길 셀이 없다 — 통째 재시도
        }
        return enumerateSolutions(regions, limit: 2).count == 1 ? regions : nil
    }

    /// 영역 r에서 `cell`을 빼도 나머지가 연결되어 있는가.
    private func removalKeepsConnected(_ regions: [[Int]], cell: GridPosition, region r: Int) -> Bool {
        var cells = [GridPosition]()
        for row in 0..<size {
            for col in 0..<size where regions[row][col] == r {
                let p = GridPosition(row: row, col: col)
                if p != cell { cells.append(p) }
            }
        }
        guard let start = cells.first else { return false }  // 영역이 비면 안 됨
        var visited = Set<GridPosition>([start])
        var stack = [start]
        let target = Set(cells)
        while let p = stack.popLast() {
            for nb in neighbors(of: p) where target.contains(nb) && !visited.contains(nb) {
                visited.insert(nb); stack.append(nb)
            }
        }
        return visited.count == cells.count
    }

    /// 주어진 영역 분할에서 규칙을 만족하는 별 배치를 최대 `limit`개까지 열거한다(셀 좌표 집합).
    private func enumerateSolutions(_ regions: [[Int]], limit: Int) -> [[GridPosition]] {
        let n = size, k = stars
        var colCount = [Int](repeating: 0, count: n)
        var regionCount = [Int](repeating: 0, count: n)
        var chosen = [Int](repeating: 0, count: n)
        var results = [[GridPosition]]()

        func recurse(_ row: Int, prevMask: Int) {
            if results.count >= limit { return }
            if row == n {
                if colCount.allSatisfy({ $0 == k }), regionCount.allSatisfy({ $0 == k }) {
                    var stars = [GridPosition]()
                    for r in 0..<n { for c in 0..<n where chosen[r] & (1 << c) != 0 { stars.append(GridPosition(row: r, col: c)) } }
                    results.append(stars)
                }
                return
            }
            let remaining = n - row
            let blocked = prevMask | (prevMask << 1) | (prevMask >> 1)
            patternLoop: for mask in patterns where mask & blocked == 0 {
                for c in 0..<n where mask & (1 << c) != 0 {
                    if colCount[c] >= k { continue patternLoop }
                    if regionCount[regions[row][c]] >= k { continue patternLoop }
                }
                for c in 0..<n where mask & (1 << c) != 0 { colCount[c] += 1; regionCount[regions[row][c]] += 1 }
                var feasible = true
                for c in 0..<n where (k - colCount[c]) > (remaining - 1) { feasible = false; break }
                if feasible { chosen[row] = mask; recurse(row + 1, prevMask: mask) }
                for c in 0..<n where mask & (1 << c) != 0 { colCount[c] -= 1; regionCount[regions[row][c]] -= 1 }
                if results.count >= limit { return }
            }
        }
        recurse(0, prevMask: 0)
        return results
    }

    // MARK: - ① 유효한 별 배치

    /// 행·열당 K개를 안 붙게 놓은 무작위 배치. 실패하면 nil(재시도).
    private func randomPlacement(using rng: inout SeededGenerator) -> [GridPosition]? {
        let n = size, k = stars
        guard !patterns.isEmpty else { return nil }

        var colCount = [Int](repeating: 0, count: n)
        var chosen = [Int](repeating: 0, count: n)  // 행별 선택 마스크

        func recurse(_ row: Int, prevMask: Int) -> Bool {
            if row == n {
                return colCount.allSatisfy { $0 == k }
            }
            let remaining = n - row
            let blocked = prevMask | (prevMask << 1) | (prevMask >> 1)
            let options = patterns.shuffled(using: &rng)
            for mask in options where mask & blocked == 0 {
                // 열 용량 검사.
                var ok = true
                for c in 0..<n where mask & (1 << c) != 0 && colCount[c] >= k { ok = false; break }
                if !ok { continue }
                for c in 0..<n where mask & (1 << c) != 0 { colCount[c] += 1 }
                // 실현 가능성: 남은 행으로 부족분을 채울 수 있는가.
                var feasible = true
                for c in 0..<n where (k - colCount[c]) > (remaining - 1) { feasible = false; break }
                if feasible {
                    chosen[row] = mask
                    if recurse(row + 1, prevMask: mask) { return true }
                }
                for c in 0..<n where mask & (1 << c) != 0 { colCount[c] -= 1 }
            }
            return false
        }

        guard recurse(0, prevMask: 0) else { return nil }
        var result = [GridPosition]()
        for r in 0..<n {
            for c in 0..<n where chosen[r] & (1 << c) != 0 { result.append(GridPosition(row: r, col: c)) }
        }
        return result
    }

    // MARK: - ② 영역 분할 (별 K개씩 그룹 → 보로노이)

    /// 별들을 K개씩 N그룹으로 묶고 보로노이로 N개의 연결 영역을 만든다. 끊기면 nil.
    private func buildRegions(stars placement: [GridPosition], using rng: inout SeededGenerator) -> [[Int]]? {
        let n = size, k = stars
        guard placement.count == n * k else { return nil }

        // 별을 K개씩 그룹으로 — 무작위 시드 + 가까운 별 순으로 채운다.
        var unassigned = placement.shuffled(using: &rng)
        var groups = [[GridPosition]]()
        while !unassigned.isEmpty {
            let seed = unassigned.removeFirst()
            var group = [seed]
            // 가까운 순으로 K−1개 더.
            unassigned.sort { manhattan(seed, $0) < manhattan(seed, $1) }
            while group.count < k, !unassigned.isEmpty {
                group.append(unassigned.removeFirst())
            }
            groups.append(group)
        }
        guard groups.count == n else { return nil }

        // 보로노이: 각 칸을 가장 가까운 별이 속한 그룹에 배정(동률은 그룹 인덱스 우선).
        var regions = [[Int]](repeating: [Int](repeating: -1, count: n), count: n)
        for r in 0..<n {
            for c in 0..<n {
                let cell = GridPosition(row: r, col: c)
                var bestGroup = -1
                var bestDist = Int.max
                for (gi, group) in groups.enumerated() {
                    let d = group.map { manhattan(cell, $0) }.min() ?? Int.max
                    if d < bestDist { bestDist = d; bestGroup = gi }
                }
                regions[r][c] = bestGroup
            }
        }

        // 검증: 영역마다 정확히 K개의 별 + 연결성.
        guard regionsValid(regions, groups: groups) else { return nil }
        return regions
    }

    /// 각 영역이 연결되어 있고 정확히 K개의 별을 포함하는가.
    private func regionsValid(_ regions: [[Int]], groups: [[GridPosition]]) -> Bool {
        let n = size, k = stars

        // 영역별 별 수.
        var starCount = [Int](repeating: 0, count: n)
        for (gi, group) in groups.enumerated() {
            for pos in group where regions[pos.row][pos.col] == gi { starCount[gi] += 1 }
        }
        guard starCount.allSatisfy({ $0 == k }) else { return false }

        // 영역 연결성: 각 영역을 BFS로 훑어 칸 수가 일치하는지.
        var total = [Int](repeating: 0, count: n)
        for r in 0..<n { for c in 0..<n { total[regions[r][c]] += 1 } }

        for target in 0..<n {
            // 첫 칸 찾기.
            var start: GridPosition?
            outer: for r in 0..<n {
                for c in 0..<n where regions[r][c] == target { start = GridPosition(row: r, col: c); break outer }
            }
            guard let start else { return false }
            var visited = Set<GridPosition>([start])
            var stack = [start]
            while let cell = stack.popLast() {
                for nb in neighbors(of: cell) where !visited.contains(nb) && regions[nb.row][nb.col] == target {
                    visited.insert(nb)
                    stack.append(nb)
                }
            }
            if visited.count != total[target] { return false }
        }
        return true
    }

    // MARK: - 헬퍼

    private func manhattan(_ a: GridPosition, _ b: GridPosition) -> Int {
        abs(a.row - b.row) + abs(a.col - b.col)
    }

    private func neighbors(of pos: GridPosition) -> [GridPosition] {
        var result = [GridPosition]()
        if pos.row > 0 { result.append(GridPosition(row: pos.row - 1, col: pos.col)) }
        if pos.row < size - 1 { result.append(GridPosition(row: pos.row + 1, col: pos.col)) }
        if pos.col > 0 { result.append(GridPosition(row: pos.row, col: pos.col - 1)) }
        if pos.col < size - 1 { result.append(GridPosition(row: pos.row, col: pos.col + 1)) }
        return result
    }

    /// 길이 n에서 K개의 비트를 가로로 안 붙게 놓는 모든 비트마스크.
    private static func rowPatterns(n: Int, k: Int) -> [Int] {
        var result = [Int]()
        func recurse(_ col: Int, _ placed: Int, _ mask: Int) {
            if placed == k { result.append(mask); return }
            if col >= n { return }
            if n - col < 2 * (k - placed) - 1 { return }
            recurse(col + 2, placed + 1, mask | (1 << col))
            recurse(col + 1, placed, mask)
        }
        recurse(0, 0, 0)
        return result
    }
}
