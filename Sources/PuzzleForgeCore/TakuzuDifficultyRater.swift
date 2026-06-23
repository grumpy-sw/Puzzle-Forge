import PuzzleKit

/// 타쿠즈(Binairo) 퍼즐의 난이도를 "끝까지 푸는 데 필요한 최소 추론 기법 계층"으로 측정한다.
///
/// 난이도 = 솔버 추론 깊이라는 공통 사양을 구현한다. 유일해 판정만 하는
/// `TakuzuSolver`(순수 백트래킹)와 달리, 사람이 쓰는 추론 기법을 계층으로 모델링해
/// "이 퍼즐을 논리적으로 풀려면 어디까지 동원해야 하는가"를 측정한다.
///
/// 기법은 상위집합 관계라 단조적이다(상위 계층은 하위 계층 추론을 모두 포함).
/// 따라서 "퍼즐을 완전히 푸는 최소 계층" = "필요한 가장 어려운 기법"이 된다.
public struct TakuzuDifficultyRater {

    /// 난이도를 가르는 추론 기법 계층 (낮을수록 쉬움).
    public enum Technique: Int, Comparable, CaseIterable, Sendable {
        /// 국소 확정: 3연속 회피 + 개수 완성 + 인접 제약. (→ easy)
        case basic = 0
        /// 줄 단위 전수 추론: 한 행/열의 모든 유효 배치에서 공통 확정 칸. (→ medium)
        case lineEnumeration = 1
        /// 전역 가정법(귀류법): 한 칸을 가정→전파→모순 시 반대값 확정. (→ hard)
        case hypothesis = 2

        public static func < (lhs: Technique, rhs: Technique) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    private let engine = TakuzuEngine()

    public init() {}

    /// 퍼즐을 푸는 데 필요한 최소 기법 → Difficulty.
    /// 단일 가정법까지 동원해도 못 풀면 `nil`(우리가 생성하는 유일해 퍼즐에선 사실상 발생하지 않으며,
    /// 발생 시 호출 측은 "hard보다 어려움"으로 취급해 단서를 복원하면 된다).
    public func rate(_ board: TakuzuBoard) -> Difficulty? {
        guard let technique = hardestTechniqueRequired(board) else { return nil }
        switch technique {
        case .basic: return .easy
        case .lineEnumeration: return .medium
        case .hypothesis: return .hard
        }
    }

    /// 완전히 푸는 최소 기법 계층. 못 풀면 nil.
    public func hardestTechniqueRequired(_ board: TakuzuBoard) -> Technique? {
        let model = Model(board: board)
        for technique in Technique.allCases {
            if case .solved = model.solve(maxTechnique: technique) {
                return technique
            }
        }
        return nil
    }
}

// MARK: - 추론 엔진

extension TakuzuDifficultyRater {

    /// 추론 상태와 규칙 적용을 담는 내부 모델. 격자는 -1(빈칸)/0/1의 정수 배열로 다룬다.
    fileprivate struct Model {
        let size: Int
        let half: Int
        /// 칸별로 걸린 제약: (파트너 위치, 같음 여부).
        let constraintsByCell: [[[ (partner: (Int, Int), equal: Bool) ]]]
        let engine = TakuzuEngine()
        let template: TakuzuBoard

        enum Outcome { case solved([[Int]]); case stalled; case contradiction }

        init(board: TakuzuBoard) {
            self.size = board.size
            self.half = board.size / 2
            self.template = board
            var table = [[[(partner: (Int, Int), equal: Bool)]]](
                repeating: [[(partner: (Int, Int), equal: Bool)]](repeating: [], count: board.size),
                count: board.size
            )
            for c in board.constraints {
                let equal = c.kind == .equal
                table[c.a.row][c.a.col].append((partner: (c.b.row, c.b.col), equal: equal))
                table[c.b.row][c.b.col].append((partner: (c.a.row, c.a.col), equal: equal))
            }
            self.constraintsByCell = table
        }

        private func initialGrid() -> [[Int]] {
            (0..<size).map { r in
                (0..<size).map { c in
                    switch template.cells[r][c] {
                    case .zero: return 0
                    case .one: return 1
                    case .empty: return -1
                    }
                }
            }
        }

        /// 주어진 최대 기법까지만 동원해 고정점까지 추론한다.
        func solve(maxTechnique: Technique) -> Outcome {
            var grid = initialGrid()
            return solve(&grid, maxTechnique: maxTechnique)
        }

        private func solve(_ grid: inout [[Int]], maxTechnique: Technique) -> Outcome {
            while true {
                switch applyBasic(&grid) {
                case .contradiction: return .contradiction
                case .changed: continue
                case .none: break
                }
                if maxTechnique >= .lineEnumeration {
                    switch applyLineEnumeration(&grid) {
                    case .contradiction: return .contradiction
                    case .changed: continue
                    case .none: break
                    }
                }
                if maxTechnique >= .hypothesis {
                    switch applyHypothesis(&grid) {
                    case .contradiction: return .contradiction
                    case .changed: continue
                    case .none: break
                    }
                }
                break
            }
            if isFull(grid) {
                return isValidComplete(grid) ? .solved(grid) : .contradiction
            }
            return .stalled
        }

        private enum Step { case changed, none, contradiction }

        // MARK: 계층 1 — 국소 확정

        private func applyBasic(_ grid: inout [[Int]]) -> Step {
            var changed = false
            for r in 0..<size {
                for c in 0..<size where grid[r][c] == -1 {
                    let zeroOK = canPlace(grid, r, c, value: 0)
                    let oneOK = canPlace(grid, r, c, value: 1)
                    if !zeroOK && !oneOK { return .contradiction }
                    if zeroOK != oneOK {
                        grid[r][c] = zeroOK ? 0 : 1
                        changed = true
                    }
                }
            }
            return changed ? .changed : .none
        }

        /// (r,c)에 value를 두는 것이 현재 격자에서 즉시 모순이 아닌가
        /// (3연속·개수 초과·인접 제약 위반이 없는가).
        private func canPlace(_ grid: [[Int]], _ r: Int, _ c: Int, value: Int) -> Bool {
            // 3연속
            if makesTriple(grid, r, c, value: value, horizontal: true) { return false }
            if makesTriple(grid, r, c, value: value, horizontal: false) { return false }
            // 개수: 이미 절반이 차 있으면 더 둘 수 없다
            if countInRow(grid, r, value) >= half { return false }
            if countInColumn(grid, c, value) >= half { return false }
            // 인접 제약
            for constraint in constraintsByCell[r][c] {
                let p = grid[constraint.partner.0][constraint.partner.1]
                guard p != -1 else { continue }
                if constraint.equal && p != value { return false }
                if !constraint.equal && p == value { return false }
            }
            return true
        }

        private func makesTriple(_ grid: [[Int]], _ r: Int, _ c: Int, value: Int, horizontal: Bool) -> Bool {
            let line: (Int) -> Int = horizontal ? { grid[r][$0] } : { grid[$0][c] }
            let idx = horizontal ? c : r
            // 양옆/위아래로 같은 값이 둘 연속이면 triple
            let n = size
            if idx >= 2, line(idx - 1) == value, line(idx - 2) == value { return true }
            if idx >= 1, idx + 1 < n, line(idx - 1) == value, line(idx + 1) == value { return true }
            if idx + 2 < n, line(idx + 1) == value, line(idx + 2) == value { return true }
            return false
        }

        private func countInRow(_ grid: [[Int]], _ r: Int, _ value: Int) -> Int {
            (0..<size).reduce(0) { $0 + (grid[r][$1] == value ? 1 : 0) }
        }
        private func countInColumn(_ grid: [[Int]], _ c: Int, _ value: Int) -> Int {
            (0..<size).reduce(0) { $0 + (grid[$1][c] == value ? 1 : 0) }
        }

        // MARK: 계층 2 — 줄 단위 전수 추론

        private func applyLineEnumeration(_ grid: inout [[Int]]) -> Step {
            var changed = false
            // 행
            for r in 0..<size {
                switch deduceLine(&grid, indices: (0..<size).map { (r, $0) }) {
                case .contradiction: return .contradiction
                case .changed: changed = true
                case .none: break
                }
            }
            // 열
            for c in 0..<size {
                switch deduceLine(&grid, indices: (0..<size).map { ($0, c) }) {
                case .contradiction: return .contradiction
                case .changed: changed = true
                case .none: break
                }
            }
            return changed ? .changed : .none
        }

        /// 한 줄(행 또는 열)의 모든 유효 완성 배치를 열거해, 모든 배치에서 값이 같은 빈칸을 확정한다.
        private func deduceLine(_ grid: inout [[Int]], indices: [(Int, Int)]) -> Step {
            let current = indices.map { grid[$0.0][$0.1] }
            let empties = current.indices.filter { current[$0] == -1 }
            guard !empties.isEmpty else { return .none }
            guard empties.count <= 18 else { return .none }  // 안전 상한 (6×6·8×8·…에선 도달 안 함)

            let zerosFixed = current.count { $0 == 0 }
            let zerosNeeded = half - zerosFixed
            guard zerosNeeded >= 0, zerosNeeded <= empties.count else { return .contradiction }

            let completedParallel = completedParallelLines(grid, indices: indices)
            let isRow = indices.first!.0 == indices.last!.0

            // 각 빈칸 위치에서 유효 완성들이 취하는 값 집합
            var seenValues = [Set<Int>](repeating: [], count: empties.count)
            var anyValid = false

            forEachCombination(of: empties.count, choose: zerosNeeded) { zeroSlots in
                var line = current
                for (i, emptyIdx) in empties.enumerated() {
                    line[emptyIdx] = zeroSlots.contains(i) ? 0 : 1
                }
                guard lineHasNoTriple(line),
                      !completedParallel.contains(line),
                      lineSatisfiesConstraints(line, indices: indices, isRow: isRow)
                else { return }
                anyValid = true
                for (i, emptyIdx) in empties.enumerated() {
                    seenValues[i].insert(line[emptyIdx])
                }
            }

            guard anyValid else { return .contradiction }

            var changed = false
            for (i, emptyIdx) in empties.enumerated() where seenValues[i].count == 1 {
                let (r, c) = indices[emptyIdx]
                grid[r][c] = seenValues[i].first!
                changed = true
            }
            return changed ? .changed : .none
        }

        /// 같은 방향(행이면 다른 완성된 행들)으로 이미 완성된 줄들. 중복 금지 추론에 쓴다.
        private func completedParallelLines(_ grid: [[Int]], indices: [(Int, Int)]) -> Set<[Int]> {
            let isRow = indices.first!.0 == indices.last!.0
            var result = Set<[Int]>()
            if isRow {
                let thisRow = indices.first!.0
                for r in 0..<size where r != thisRow {
                    let line = (0..<size).map { grid[r][$0] }
                    if !line.contains(-1) { result.insert(line) }
                }
            } else {
                let thisCol = indices.first!.1
                for c in 0..<size where c != thisCol {
                    let line = (0..<size).map { grid[$0][c] }
                    if !line.contains(-1) { result.insert(line) }
                }
            }
            return result
        }

        private func lineHasNoTriple(_ line: [Int]) -> Bool {
            guard line.count >= 3 else { return true }
            for i in 0...(line.count - 3) where line[i] != -1 {
                if line[i] == line[i + 1], line[i] == line[i + 2] { return false }
            }
            return true
        }

        /// 같은 줄 안에 양 끝이 모두 들어오는 인접 제약만 검사한다 (줄을 가로지르는 제약은 계층 1이 담당).
        private func lineSatisfiesConstraints(_ line: [Int], indices: [(Int, Int)], isRow: Bool) -> Bool {
            let positionToSlot: [String: Int] = Dictionary(
                uniqueKeysWithValues: indices.enumerated().map { ("\($1.0),\($1.1)", $0) }
            )
            for (slot, pos) in indices.enumerated() {
                for constraint in constraintsByCell[pos.0][pos.1] {
                    let key = "\(constraint.partner.0),\(constraint.partner.1)"
                    guard let partnerSlot = positionToSlot[key] else { continue }
                    let a = line[slot], b = line[partnerSlot]
                    guard a != -1, b != -1 else { continue }
                    if constraint.equal && a != b { return false }
                    if !constraint.equal && a == b { return false }
                }
            }
            return true
        }

        // MARK: 계층 3 — 가정법(귀류법)

        private func applyHypothesis(_ grid: inout [[Int]]) -> Step {
            for r in 0..<size {
                for c in 0..<size where grid[r][c] == -1 {
                    for value in [0, 1] {
                        var trial = grid
                        trial[r][c] = value
                        // 가정 전파는 계층 2까지만 (가정 안의 가정은 안 쓴다 = 단일 깊이)
                        if case .contradiction = solve(&trial, maxTechnique: .lineEnumeration) {
                            grid[r][c] = 1 - value
                            return .changed
                        }
                    }
                }
            }
            return .none
        }

        // MARK: 검증

        private func isFull(_ grid: [[Int]]) -> Bool {
            grid.allSatisfy { !$0.contains(-1) }
        }

        private func isValidComplete(_ grid: [[Int]]) -> Bool {
            var lines = [String]()
            for r in 0..<size {
                lines.append(String((0..<size).map { grid[r][$0] == 0 ? "0" : "1" }))
            }
            let board = TakuzuBoard(lines: lines, constraints: template.constraints)
            return engine.isComplete(board)
        }
    }
}

// MARK: - 조합 생성

extension TakuzuDifficultyRater.Model {
    /// n개 슬롯 중 k개를 고르는 모든 조합을 콜백으로 흘린다 (할당 최소화를 위해 in-place).
    fileprivate func forEachCombination(of n: Int, choose k: Int, _ body: (Set<Int>) -> Void) {
        guard k >= 0, k <= n else { return }
        if k == 0 { body([]); return }
        var chosen = [Int]()
        chosen.reserveCapacity(k)
        func recurse(_ start: Int) {
            if chosen.count == k { body(Set(chosen)); return }
            // 남은 슬롯이 충분한 동안만 진행
            let remaining = k - chosen.count
            var i = start
            while i <= n - remaining {
                chosen.append(i)
                recurse(i + 1)
                chosen.removeLast()
                i += 1
            }
        }
        recurse(0)
    }
}
