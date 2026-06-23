/// Easy as ABC 해 카운터. 가장자리 단서(+이미 놓인 글자가 있다면 그것)만으로
/// 완성 가능한 격자의 수를 센다. 생성기의 **유일해** 검증에 쓴다.
///
/// **행 단위 백트래킹**: 한 행은 "K개 글자를 한 번씩 + 나머지 빈칸"인 패턴이다. 가능한 행 패턴을
/// 한 번 열거해 두고, 행을 위에서 아래로 채우며 열 제약(글자 중복 금지·열당 K개·상/하 단서)으로
/// 가지치기한다. 셀 단위보다 수 자릿수 빠르다 — 희소한 7×7도 즉시 푼다.
///
/// 핵심:
///  - 각 행 패턴은 좌/우 단서(첫·마지막 보이는 글자)와 이미 놓인 글자에 미리 맞춰 걸러둔다.
///  - 열 글자 수: 한 행이 열당 글자 0~1개를 더하므로, "남은 행으로 부족한 글자를 채울 수 있는가"로 자른다.
///    행마다 정확히 K개를 놓으므로 끝에 가면 모든 열이 정확히 K개가 된다(합 = K·N, 각 ≤ K).
///  - 상단 단서: 어떤 열에 처음 글자가 놓이는 순간(가장 위) 검사. 하단 단서: 마지막에 검사.
public struct EasyAsABCSolver: PuzzleSolver {
    public init() {}

    public func solutionCount(_ board: EasyAsABCBoard, limit: Int) -> Int {
        let n = board.size, k = board.letters
        guard k >= 1, k <= n else { return 0 }

        let top = board.top.map { $0 ?? -1 }
        let bottom = board.bottom.map { $0 ?? -1 }
        let left = board.left.map { $0 ?? -1 }
        let right = board.right.map { $0 ?? -1 }

        // 이미 놓인 글자는 고정 제약(빈칸은 자유로 둔다). 보통은 빈 보드.
        var fixedAt = [[Int]](repeating: [Int](repeating: -1, count: n), count: n)
        for r in 0..<n {
            for c in 0..<n {
                if case let .letter(value) = board.cells[r][c] { fixedAt[r][c] = value }
            }
        }

        // 모든 행 패턴(길이 n, 글자 0‥k−1을 한 번씩 + 나머지 −1)을 한 번 열거한다.
        let patterns = allRowPatterns(n: n, k: k)

        // 행마다 좌/우 단서·고정 글자에 맞는 패턴만 남긴다.
        var patternsForRow = [[[Int]]](repeating: [], count: n)
        for r in 0..<n {
            patternsForRow[r] = patterns.filter { pattern in
                if left[r] != -1, firstLetter(pattern, reversed: false) != left[r] { return false }
                if right[r] != -1, firstLetter(pattern, reversed: true) != right[r] { return false }
                for c in 0..<n where fixedAt[r][c] != -1 && pattern[c] != fixedAt[r][c] { return false }
                return true
            }
            if patternsForRow[r].isEmpty { return 0 }  // 한 행이라도 불가능하면 무해
        }

        var colUsed = [Int](repeating: 0, count: n)
        var colCount = [Int](repeating: 0, count: n)
        var colLast = [Int](repeating: -1, count: n)  // 열의 가장 아래(마지막 놓인) 글자
        var found = 0

        func recurse(_ row: Int) {
            if found >= limit { return }
            if row == n {
                for c in 0..<n where bottom[c] != -1 && colLast[c] != bottom[c] { return }
                found += 1
                return
            }
            let remainingRows = n - 1 - row

            patternLoop: for pattern in patternsForRow[row] {
                // 열 제약 검사(적용 전 읽기만).
                for c in 0..<n {
                    let letter = pattern[c]
                    guard letter >= 0 else { continue }
                    if colUsed[c] & (1 << letter) != 0 { continue patternLoop }      // 열 중복
                    if colCount[c] >= k { continue patternLoop }                      // 열 초과
                    if colCount[c] == 0, top[c] != -1, letter != top[c] { continue patternLoop }  // 상단 단서
                }
                // 적용.
                var prevLast = [Int](repeating: -1, count: n)
                for c in 0..<n where pattern[c] >= 0 {
                    colUsed[c] |= 1 << pattern[c]; colCount[c] += 1
                    prevLast[c] = colLast[c]; colLast[c] = pattern[c]
                }
                // 열 글자 수 실현 가능성: 남은 행으로 부족분을 채울 수 있어야 한다.
                var feasible = true
                for c in 0..<n where (k - colCount[c]) > remainingRows { feasible = false; break }
                if feasible { recurse(row + 1) }
                // 되돌리기.
                for c in 0..<n where pattern[c] >= 0 {
                    colUsed[c] &= ~(1 << pattern[c]); colCount[c] -= 1; colLast[c] = prevLast[c]
                }
                if found >= limit { return }
            }
        }

        recurse(0)
        return found
    }

    /// 길이 n에서 글자 0‥k−1을 한 번씩 놓고 나머지는 −1(빈칸)인 모든 행 패턴.
    private func allRowPatterns(n: Int, k: Int) -> [[Int]] {
        var result = [[Int]]()
        var pattern = [Int](repeating: -1, count: n)
        func recurse(_ pos: Int, _ used: Int, _ placed: Int) {
            if pos == n { if placed == k { result.append(pattern) }; return }
            // 빈칸 — 남은 칸으로 남은 글자를 채울 수 있을 때만(남은 글자 수 ≤ 이 칸 이후 칸 수).
            if (k - placed) <= n - 1 - pos {
                recurse(pos + 1, used, placed)  // pattern[pos] = -1
            }
            // 글자.
            if placed < k {
                for letter in 0..<k where used & (1 << letter) == 0 {
                    pattern[pos] = letter
                    recurse(pos + 1, used | (1 << letter), placed + 1)
                    pattern[pos] = -1
                }
            }
        }
        recurse(0, 0, 0)
        return result
    }

    private func firstLetter(_ line: [Int], reversed: Bool) -> Int {
        let indices = reversed ? Array((0..<line.count).reversed()) : Array(0..<line.count)
        for i in indices where line[i] >= 0 { return line[i] }
        return -1
    }
}
