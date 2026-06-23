import PuzzleKit

/// 시카쿠 퍼즐의 난이도를 "끝까지 푸는 데 필요한 최소 추론 기법 계층"으로 측정한다.
///
/// `TakuzuDifficultyRater`와 같은 틀이다(난이도 = 솔버 추론 깊이). 유일해만 판정하는
/// `ShikakuSolver`(순수 백트래킹)와 달리, 사람이 쓰는 제약 전파 기법을 계층으로 모델링해
/// "이 퍼즐을 논리적으로 풀려면 어디까지 동원해야 하는가"를 측정한다.
///
/// 각 단서를 변수로, "그 단서를 정확히 하나만 덮으면서 넓이가 일치하는 직사각형 후보들"을
/// 도메인으로 보는 제약 충족 문제(CSP)로 다룬다. 상위 계층은 하위 계층 추론을 포함하므로
/// 단조적이고, "완전히 푸는 최소 계층" = "필요한 가장 어려운 기법"이 된다.
public struct ShikakuDifficultyRater {

    /// 난이도를 가르는 추론 기법 계층 (낮을수록 쉬움).
    public enum Technique: Int, Comparable, CaseIterable, Sendable {
        /// 단일 후보 확정 + 겹침 전파. (→ easy)
        case singletons = 0
        /// 강제 칸(한 칸을 덮을 수 있는 단서가 유일) + 고아 제거(arc 일관성). (→ medium)
        case elimination = 1
        /// 가정법(귀류법): 후보 하나를 가정→전파→모순 시 제거. (→ hard)
        case hypothesis = 2

        public static func < (lhs: Technique, rhs: Technique) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    public init() {}

    /// 퍼즐을 푸는 데 필요한 최소 기법 → Difficulty.
    /// 단일 가정법까지 동원해도 못 풀면 `nil`.
    public func rate(_ board: ShikakuBoard) -> Difficulty? {
        guard let technique = hardestTechniqueRequired(board) else { return nil }
        switch technique {
        case .singletons: return .easy
        case .elimination: return .medium
        case .hypothesis: return .hard
        }
    }

    /// 완전히 푸는 최소 기법 계층. 못 풀면 nil.
    public func hardestTechniqueRequired(_ board: ShikakuBoard) -> Technique? {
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

extension ShikakuDifficultyRater {

    /// 단서별 후보 직사각형(도메인) 위에서 제약 전파를 수행하는 내부 모델.
    fileprivate struct Model {
        typealias Rect = ShikakuBoard.Rect
        let size: Int
        let clues: [ShikakuBoard.Clue]
        /// 단서별 초기 후보 도메인.
        let initialDomains: [[Rect]]

        enum Outcome { case solved; case stalled; case contradiction }

        init(board: ShikakuBoard) {
            self.size = board.size
            self.clues = board.clues
            self.initialDomains = board.clues.map { Self.candidateRects(for: $0, size: board.size, clues: board.clues) }
        }

        func solve(maxTechnique: Technique) -> Outcome {
            var domains = initialDomains
            return solve(&domains, maxTechnique: maxTechnique)
        }

        private func solve(_ domains: inout [[Rect]], maxTechnique: Technique) -> Outcome {
            if domains.contains(where: \.isEmpty) { return .contradiction }
            while true {
                switch propagateSingletons(&domains) {
                case .contradiction: return .contradiction
                case .changed: continue
                case .none: break
                }
                if maxTechnique >= .elimination {
                    switch propagateElimination(&domains) {
                    case .contradiction: return .contradiction
                    case .changed: continue
                    case .none: break
                    }
                }
                if maxTechnique >= .hypothesis {
                    switch propagateHypothesis(&domains) {
                    case .contradiction: return .contradiction
                    case .changed: continue
                    case .none: break
                    }
                }
                break
            }
            if domains.allSatisfy({ $0.count == 1 }) {
                return tilesFully(domains) ? .solved : .contradiction
            }
            return .stalled
        }

        private enum Step { case changed, none, contradiction }

        // MARK: 계층 1 — 단일 후보 + 겹침 전파

        private func propagateSingletons(_ domains: inout [[Rect]]) -> Step {
            let singles: [(Int, Rect)] = domains.enumerated().compactMap {
                $0.element.count == 1 ? ($0.offset, $0.element[0]) : nil
            }
            // 확정된 두 직사각형이 겹치면 모순
            for a in 0..<singles.count {
                for b in (a + 1)..<singles.count where singles[a].1.overlaps(singles[b].1) {
                    return .contradiction
                }
            }
            var changed = false
            for i in domains.indices where domains[i].count > 1 {
                let before = domains[i].count
                domains[i].removeAll { cand in
                    singles.contains { (j, rect) in j != i && cand.overlaps(rect) }
                }
                if domains[i].isEmpty { return .contradiction }
                if domains[i].count != before { changed = true }
            }
            return changed ? .changed : .none
        }

        // MARK: 계층 2 — 강제 칸 + 고아 제거

        private func propagateElimination(_ domains: inout [[Rect]]) -> Step {
            var changed = false

            // 강제 칸: 한 칸을 덮을 수 있는 단서가 유일하면, 그 단서는 그 칸을 덮는 후보만 남는다
            for r in 0..<size {
                for c in 0..<size {
                    let cell = GridPosition(row: r, col: c)
                    var owners = Set<Int>()
                    for i in domains.indices where domains[i].contains(where: { $0.contains(cell) }) {
                        owners.insert(i)
                    }
                    if owners.isEmpty { return .contradiction }  // 아무도 못 덮는 칸
                    if owners.count == 1 {
                        let i = owners.first!
                        let before = domains[i].count
                        domains[i].removeAll { !$0.contains(cell) }
                        if domains[i].isEmpty { return .contradiction }
                        if domains[i].count != before { changed = true }
                    }
                }
            }

            // 고아 제거(arc 일관성): 어떤 후보를 놓으면 다른 단서의 후보가 0개가 되면 그 후보 제거
            let snapshot = domains  // 수정 중 읽기 충돌(배타적 접근) 회피
            for i in domains.indices where domains[i].count > 1 {
                let before = domains[i].count
                domains[i].removeAll { cand in
                    snapshot.indices.contains { j in
                        j != i && !snapshot[j].isEmpty && snapshot[j].allSatisfy { $0.overlaps(cand) }
                    }
                }
                if domains[i].isEmpty { return .contradiction }
                if domains[i].count != before { changed = true }
            }
            return changed ? .changed : .none
        }

        // MARK: 계층 3 — 가정법(귀류법)

        private func propagateHypothesis(_ domains: inout [[Rect]]) -> Step {
            for i in domains.indices where domains[i].count > 1 {
                for cand in domains[i] {
                    var trial = domains
                    trial[i] = [cand]
                    // 가정 전파는 계층 2까지만 (단일 깊이 가정)
                    if case .contradiction = solve(&trial, maxTechnique: .elimination) {
                        domains[i].removeAll { $0 == cand }
                        if domains[i].isEmpty { return .contradiction }
                        return .changed
                    }
                }
            }
            return .none
        }

        // MARK: 검증

        /// 모든 단서가 확정된 상태에서 보드가 빈틈·겹침 없이 정확히 덮였는가.
        private func tilesFully(_ domains: [[Rect]]) -> Bool {
            var count = [[Int]](repeating: [Int](repeating: 0, count: size), count: size)
            for domain in domains {
                for pos in domain[0].positions { count[pos.row][pos.col] += 1 }
            }
            return count.allSatisfy { $0.allSatisfy { $0 == 1 } }
        }

        // MARK: 후보 생성 (ShikakuSolver와 동일 규칙)

        /// 단서를 정확히 1개(자기 자신)만 포함하고 넓이가 일치하는 모든 직사각형.
        static func candidateRects(for clue: ShikakuBoard.Clue, size: Int, clues: [ShikakuBoard.Clue]) -> [Rect] {
            let area = clue.area
            var result = [Rect]()
            for width in 1...area where area % width == 0 {
                let height = area / width
                guard width <= size, height <= size else { continue }
                let r = clue.position.row
                let c = clue.position.col
                for top in max(0, r - height + 1)...min(r, size - height) {
                    for left in max(0, c - width + 1)...min(c, size - width) {
                        let rect = Rect(
                            from: GridPosition(row: top, col: left),
                            to: GridPosition(row: top + height - 1, col: left + width - 1)
                        )
                        if clues.count(where: { rect.contains($0.position) }) == 1 {
                            result.append(rect)
                        }
                    }
                }
            }
            return result
        }
    }
}
