import PuzzleKit

/// 타쿠즈 생성기 (혼합 — 주어진 칸 + 인접 =/× 힌트, Tango 스타일).
///
/// **난이도는 "고정 칸 수"로 정의한다** — 단서가 많을수록 쉽다. 추론 깊이(`maxTechnique`)는
/// 천장 역할만 한다: 그 깊이를 넘어야(예: 가정법/추측) 풀리는 칸 제거는 거부해, 의도한
/// 티어보다 어려워지지 않게 막는다. 이렇게 하면 medium·hard처럼 추론 깊이가 같은 티어도
/// 단서 수만으로 부드럽게 구분되고, 추측이 필요 없는 티어는 순수 논리로 끝까지 풀린다.
///
/// ① 랜덤 완성 해 생성 → ② 해와 일치하는 =/× 힌트 후보를 무작위로 뿌린다
/// → ③ 모든 칸이 단서인 상태에서 시작해, 유일해가 유지되고 `maxTechnique` 안에서 풀리는 한
///    칸을 무작위로 제거한다. 단, 고정 칸 수가 `targetGivens`로 떨어지면 멈춘다.
/// → ④ 양 끝이 모두 주어진 칸이라 추론·표시에 군더더기인 힌트는 제거한다.
public struct TakuzuGenerator: PuzzleGenerator {
    private let rater = TakuzuDifficultyRater()
    public let size: Int
    /// 처음 뿌릴 =/× 힌트 후보 개수. 칸 제거가 진행되며 일부는 살아남아 화면에 뜬다.
    public let hintCandidates: Int

    public init(size: Int = 6, hintCandidates: Int = 4) {
        precondition(size % 2 == 0, "타쿠즈는 짝수 크기여야 한다")
        self.size = size
        self.hintCandidates = hintCandidates
    }

    /// 추론 깊이 기반 옛 API. 이제는 단서 수 기반으로 재해석한다(난이도 모델 변경, `StandardContent` 참고).
    /// 프로토콜 적합용으로만 남겨둔다 — 제품 생성은 아래 `generate(targetGivens:maxTechnique:)`를 쓴다.
    public func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> TakuzuBoard {
        let maxTechnique: TakuzuDifficultyRater.Technique
        let targetGivens: Int
        switch difficulty {
        case .easy:   (maxTechnique, targetGivens) = (.basic, size * size * 5 / 9)
        case .medium: (maxTechnique, targetGivens) = (.lineEnumeration, size * size * 4 / 9)
        case .hard:   (maxTechnique, targetGivens) = (.hypothesis, size * size * 3 / 9)
        }
        return generate(targetGivens: targetGivens, maxTechnique: maxTechnique, using: &rng)
    }

    /// 제품 생성 진입점. 고정 칸이 `targetGivens`에 닿을 때까지, 그리고 `maxTechnique` 안에서
    /// 유일하게 풀리는 한 칸을 제거한다. 천장 때문에 더 못 줄이면 더 쉬운(단서 많은) 채로 멈춘다.
    public func generate(
        targetGivens: Int,
        maxTechnique: TakuzuDifficultyRater.Technique,
        using rng: inout SeededGenerator
    ) -> TakuzuBoard {
        let solution = fullSolution(using: &rng)
        let constraints = candidateConstraints(solution: solution, count: hintCandidates, using: &rng)

        var given = [[Bool]](repeating: [Bool](repeating: true, count: size), count: size)
        var order = [(Int, Int)]()
        for r in 0..<size { for c in 0..<size { order.append((r, c)) } }
        order.shuffle(using: &rng)

        var givenCount = size * size
        for (r, c) in order {
            if givenCount <= targetGivens { break }
            given[r][c] = false
            let candidate = board(solution: solution, given: given, constraints: constraints)
            // 의도한 추론 깊이 안에서 풀리면 제거를 확정한다. 레이터의 기법은 모두 건전해서
            // (모든 유효 완성이 일치할 때만 칸을 확정) 끝까지 풀린다는 것은 곧 유일해라는 뜻이다.
            // 따라서 별도의 백트래킹 유일성 검사(hasUniqueSolution)는 중복이라 두지 않는다.
            if let technique = rater.hardestTechniqueRequired(candidate),
               technique <= maxTechnique {
                givenCount -= 1
            } else {
                given[r][c] = true  // 못 풀거나(유일성 깨짐 포함) 천장을 넘으면 되돌린다
            }
        }

        // 양 끝이 다 주어진 힌트는 추론·표시 모두 군더더기 → 제거 (유일성·난이도에 영향 없음)
        let keptConstraints = constraints.filter {
            !given[$0.a.row][$0.a.col] || !given[$0.b.row][$0.b.col]
        }
        return board(solution: solution, given: given, constraints: keptConstraints)
    }

    /// 해와 일치하는 인접(가로/세로) =/× 힌트 후보를 count개 무작위로 고른다.
    private func candidateConstraints(
        solution: [[Int]], count: Int, using rng: inout SeededGenerator
    ) -> [TakuzuBoard.Constraint] {
        var pairs = [(GridPosition, GridPosition)]()
        for r in 0..<size {
            for c in 0..<size {
                if c + 1 < size { pairs.append((GridPosition(row: r, col: c), GridPosition(row: r, col: c + 1))) }
                if r + 1 < size { pairs.append((GridPosition(row: r, col: c), GridPosition(row: r + 1, col: c))) }
            }
        }
        pairs.shuffle(using: &rng)
        return pairs.prefix(count).map { a, b in
            let equal = solution[a.row][a.col] == solution[b.row][b.col]
            return TakuzuBoard.Constraint(a: a, b: b, kind: equal ? .equal : .different)
        }
    }

    // MARK: - 완성 해

    /// 규칙을 만족하는 완성 보드를 랜덤 생성한다 (값 순서를 시드로 섞어 백트래킹).
    private func fullSolution(using rng: inout SeededGenerator) -> [[Int]] {
        var cells = [[Int]](repeating: [Int](repeating: -1, count: size), count: size)
        _ = fill(&cells, row: 0, col: 0, using: &rng)
        return cells
    }

    private func fill(_ cells: inout [[Int]], row: Int, col: Int, using rng: inout SeededGenerator) -> Bool {
        guard row < size else { return true }
        let (nextRow, nextCol) = col + 1 < size ? (row, col + 1) : (row + 1, 0)

        for value in [0, 1].shuffled(using: &rng) {
            cells[row][col] = value
            if isPartialValid(cells, row: row, col: col),
               fill(&cells, row: nextRow, col: nextCol, using: &rng) {
                return true
            }
            cells[row][col] = -1
        }
        return false
    }

    /// (row,col)에 막 값을 넣은 직후의 부분 유효성: 3연속·개수 초과·줄 중복 금지.
    private func isPartialValid(_ cells: [[Int]], row: Int, col: Int) -> Bool {
        let half = size / 2

        // 가로 3연속
        if col >= 2, cells[row][col] == cells[row][col - 1], cells[row][col] == cells[row][col - 2] { return false }
        // 세로 3연속
        if row >= 2, cells[row][col] == cells[row - 1][col], cells[row][col] == cells[row - 2][col] { return false }

        // 행 개수 초과
        var zeros = 0, ones = 0
        for c in 0..<size where cells[row][c] != -1 {
            cells[row][c] == 0 ? (zeros += 1) : (ones += 1)
        }
        if zeros > half || ones > half { return false }

        // 열 개수 초과
        zeros = 0; ones = 0
        for r in 0..<size where cells[r][col] != -1 {
            cells[r][col] == 0 ? (zeros += 1) : (ones += 1)
        }
        if zeros > half || ones > half { return false }

        // 완성된 행/열 중복
        if col == size - 1, hasDuplicateCompleteRow(cells, upTo: row) { return false }
        if row == size - 1, hasDuplicateCompleteColumn(cells, upTo: col) { return false }

        return true
    }

    private func hasDuplicateCompleteRow(_ cells: [[Int]], upTo row: Int) -> Bool {
        let current = cells[row]
        for r in 0..<row where cells[r] == current { return true }
        return false
    }

    private func hasDuplicateCompleteColumn(_ cells: [[Int]], upTo col: Int) -> Bool {
        let current = (0..<size).map { cells[$0][col] }
        for c in 0..<col {
            if (0..<size).map({ cells[$0][c] }) == current { return true }
        }
        return false
    }

    // MARK: - 보드 조립

    private func board(
        solution: [[Int]], given: [[Bool]], constraints: [TakuzuBoard.Constraint]
    ) -> TakuzuBoard {
        var lines = [String]()
        for r in 0..<size {
            var line = ""
            for c in 0..<size {
                if given[r][c] {
                    line += solution[r][c] == 0 ? "0" : "1"
                } else {
                    line += "."
                }
            }
            lines.append(line)
        }
        return TakuzuBoard(lines: lines, constraints: constraints)
    }
}
