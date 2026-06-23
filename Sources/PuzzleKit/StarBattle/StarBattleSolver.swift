/// Star Battle 해 카운터. 영역 분할(+이미 놓인 별/배제점이 있다면 그것)으로 완성 가능한
/// 별 배치의 수를 센다. 생성기의 **유일해** 검증에 쓴다.
///
/// **행 단위 백트래킹**: 각 행은 "K개의 별을 가로로 안 붙게 놓는" 패턴이다. 가능한 행 패턴
/// (k개 비트, 좌우 인접 금지)을 한 번 열거해 두고, 위에서 아래로 채우며
///  - 윗행 별과의 세로·대각 인접 금지,
///  - 열별 별 수 ≤ K,
///  - 영역별 별 수 ≤ K,
///  - 이미 놓인 별/배제점(고정 제약)
/// 으로 가지치기한다. 끝에서 모든 열·영역이 정확히 K개인지 확인한다.
public struct StarBattleSolver: PuzzleSolver {
    public init() {}

    public func solutionCount(_ board: StarBattleBoard, limit: Int) -> Int {
        let n = board.size, k = board.stars
        guard k >= 1, 2 * k <= n + 1 else { return 0 }  // 한 줄에 K개를 안 붙게 넣을 수 없으면 무해

        // 고정 제약: 별이 강제된 칸 / 별 금지(배제점) 칸을 행별 비트마스크로.
        var forcedStar = [Int](repeating: 0, count: n)
        var forbidden = [Int](repeating: 0, count: n)
        for r in 0..<n {
            for c in 0..<n {
                switch board.marks[r][c] {
                case .star: forcedStar[r] |= 1 << c
                case .dot:  forbidden[r] |= 1 << c
                case .empty: break
                }
            }
        }

        // 영역 id를 행별로 펼쳐 둔다.
        let regions = board.regions

        // 한 행에 K개를 가로로 안 붙게 놓는 모든 패턴(비트마스크).
        let allPatterns = rowPatterns(n: n, k: k)

        // 행마다 고정 제약에 맞는 패턴만 남긴다.
        var patternsForRow = [[Int]](repeating: [], count: n)
        for r in 0..<n {
            patternsForRow[r] = allPatterns.filter { mask in
                (mask & forcedStar[r]) == forcedStar[r] && (mask & forbidden[r]) == 0
            }
            if patternsForRow[r].isEmpty { return 0 }
        }

        var colCount = [Int](repeating: 0, count: n)
        var regionCount = [Int](repeating: 0, count: n)
        var found = 0

        func recurse(_ row: Int, prevMask: Int) {
            if found >= limit { return }
            if row == n {
                if colCount.allSatisfy({ $0 == k }), regionCount.allSatisfy({ $0 == k }) { found += 1 }
                return
            }
            let remainingRows = n - row
            // 윗행 별과 세로·대각으로 겹치는 열은 금지.
            let blocked = prevMask | (prevMask << 1) | (prevMask >> 1)

            patternLoop: for mask in patternsForRow[row] {
                if mask & blocked != 0 { continue }

                // 열·영역 용량 검사 + 적용 준비.
                for c in 0..<n where mask & (1 << c) != 0 {
                    if colCount[c] >= k { continue patternLoop }
                    if regionCount[regions[row][c]] >= k { continue patternLoop }
                }
                // 적용.
                for c in 0..<n where mask & (1 << c) != 0 {
                    colCount[c] += 1
                    regionCount[regions[row][c]] += 1
                }
                // 실현 가능성: 남은 행(remainingRows−1개)으로 각 열의 부족분을 채울 수 있어야 한다.
                var feasible = true
                for c in 0..<n where (k - colCount[c]) > (remainingRows - 1) { feasible = false; break }
                if feasible { recurse(row + 1, prevMask: mask) }
                // 되돌리기.
                for c in 0..<n where mask & (1 << c) != 0 {
                    colCount[c] -= 1
                    regionCount[regions[row][c]] -= 1
                }
                if found >= limit { return }
            }
        }

        recurse(0, prevMask: 0)
        return found
    }

    /// 길이 n에서 K개의 비트를 가로로 안 붙게(인접 금지) 놓는 모든 비트마스크.
    /// 별을 놓으면 다음 칸은 강제로 비우므로(col+2) 가로 인접이 생기지 않는다.
    private func rowPatterns(n: Int, k: Int) -> [Int] {
        var result = [Int]()
        func recurse(_ col: Int, _ placed: Int, _ mask: Int) {
            if placed == k { result.append(mask); return }
            if col >= n { return }
            // 남은 칸으로 남은 별을 안 붙게 놓을 수 있는지 가벼운 컷(각 별마다 최소 2칸, 마지막은 1칸).
            if n - col < 2 * (k - placed) - 1 { return }
            // 이 칸에 별을 놓고 다음 칸은 건너뛴다.
            recurse(col + 2, placed + 1, mask | (1 << col))
            // 이 칸을 비운다.
            recurse(col + 1, placed, mask)
        }
        recurse(0, 0, 0)
        return result
    }
}
