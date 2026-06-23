import PuzzleKit

/// 하시(橋をかけろ) 퍼즐의 난이도를 "끝까지 푸는 데 필요한 최소 추론 기법 계층"으로 측정한다.
///
/// `TakuzuDifficultyRater`·`ShikakuDifficultyRater`와 같은 틀이다(난이도 = 솔버 추론 깊이).
/// 유일해만 판정하는 `HashiSolver`(순수 백트래킹)와 달리, 사람이 쓰는 제약 전파 기법을
/// 계층으로 모델링한다.
///
/// 인접한 섬 쌍을 잇는 잠재 다리(엣지)를 변수로, 도메인을 {0,1,2}(다리 수)로 보는 제약 충족
/// 문제(CSP)로 다룬다. 제약: 각 섬의 다리 수 합 = 요구치, 다리는 교차 불가, 전체가 연결.
/// 상위 계층은 하위 계층 추론을 포함하므로 단조적이고, "완전히 푸는 최소 계층"이 난이도다.
public struct HashiDifficultyRater {

    /// 난이도를 가르는 추론 기법 계층 (낮을수록 쉬움).
    public enum Technique: Int, Comparable, CaseIterable, Sendable {
        /// 차수 구간 전파 + 교차 제거. (→ easy)
        case degree = 0
        /// 연결성: 컷 엣지(없으면 그래프가 끊기는 다리)는 반드시 ≥1. (→ medium)
        case connectivity = 1
        /// 가정법(귀류법): 엣지 값을 가정→전파→모순 시 제거. (→ hard)
        case hypothesis = 2

        public static func < (lhs: Technique, rhs: Technique) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    public init() {}

    /// 퍼즐을 푸는 데 필요한 최소 기법 → Difficulty. 단일 가정법까지 동원해도 못 풀면 `nil`.
    public func rate(_ board: HashiBoard) -> Difficulty? {
        guard let technique = hardestTechniqueRequired(board) else { return nil }
        switch technique {
        case .degree: return .easy
        case .connectivity: return .medium
        case .hypothesis: return .hard
        }
    }

    /// 완전히 푸는 최소 기법 계층. 못 풀면 nil.
    public func hardestTechniqueRequired(_ board: HashiBoard) -> Technique? {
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

extension HashiDifficultyRater {

    /// 잠재 다리(엣지)별 가능한 다리 수 도메인 위에서 제약 전파를 수행하는 내부 모델.
    fileprivate struct Model {
        struct Edge { let a: GridPosition; let b: GridPosition; let horizontal: Bool }

        let positions: [GridPosition]
        let required: [Int]
        let islandIndex: [GridPosition: Int]
        let edges: [Edge]
        let incident: [[Int]]   // 섬별 닿는 엣지 인덱스
        let crossing: [[Int]]   // 엣지별 교차하는 엣지 인덱스

        enum Outcome { case solved; case stalled; case contradiction }

        init(board: HashiBoard) {
            self.positions = board.islands.map(\.position)
            self.required = board.islands.map(\.required)
            var index = [GridPosition: Int]()
            for (i, p) in positions.enumerated() { index[p] = i }
            self.islandIndex = index
            self.edges = Self.candidateEdges(board)

            var inc = [[Int]](repeating: [], count: positions.count)
            for (i, e) in edges.enumerated() {
                inc[index[e.a]!].append(i)
                inc[index[e.b]!].append(i)
            }
            self.incident = inc

            var cross = [[Int]](repeating: [], count: edges.count)
            for i in 0..<edges.count {
                for j in (i + 1)..<edges.count where Self.edgesCross(edges[i], edges[j]) {
                    cross[i].append(j)
                    cross[j].append(i)
                }
            }
            self.crossing = cross
        }

        func solve(maxTechnique: Technique) -> Outcome {
            var domains = [Set<Int>](repeating: [0, 1, 2], count: edges.count)
            return solve(&domains, maxTechnique: maxTechnique)
        }

        private func solve(_ domains: inout [Set<Int>], maxTechnique: Technique) -> Outcome {
            if domains.contains(where: \.isEmpty) { return .contradiction }
            while true {
                switch propagateDegreeAndCrossing(&domains) {
                case .contradiction: return .contradiction
                case .changed: continue
                case .none: break
                }
                if maxTechnique >= .connectivity {
                    switch propagateConnectivity(&domains) {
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
                return isValidSolution(domains) ? .solved : .contradiction
            }
            return .stalled
        }

        private enum Step { case changed, none, contradiction }

        // MARK: 계층 1 — 차수 구간 전파 + 교차 제거

        private func propagateDegreeAndCrossing(_ domains: inout [Set<Int>]) -> Step {
            var changed = false

            for k in positions.indices {
                let R = required[k]
                let E = incident[k]
                let sumMin = E.reduce(0) { $0 + domains[$1].min()! }
                let sumMax = E.reduce(0) { $0 + domains[$1].max()! }
                if sumMin > R || sumMax < R { return .contradiction }
                for e in E {
                    let eMin = domains[e].min()!, eMax = domains[e].max()!
                    let lower = R - (sumMax - eMax)   // 다른 엣지를 최대로 써도 이만큼은 필요
                    let upper = R - (sumMin - eMin)   // 다른 엣지를 최소로 써도 이만큼이 한계
                    let before = domains[e].count
                    domains[e] = domains[e].filter { $0 >= lower && $0 <= upper }
                    if domains[e].isEmpty { return .contradiction }
                    if domains[e].count != before { changed = true }
                }
            }

            // 교차: 한 엣지가 확정적으로 양수면(min≥1) 교차 엣지는 0이어야 한다
            for i in edges.indices {
                guard domains[i].min()! >= 1 else { continue }
                for j in crossing[i] {
                    if domains[j].min()! >= 1 { return .contradiction }  // 둘 다 양수 불가
                    let before = domains[j].count
                    domains[j] = domains[j].filter { $0 == 0 }
                    if domains[j].isEmpty { return .contradiction }
                    if domains[j].count != before { changed = true }
                }
            }
            return changed ? .changed : .none
        }

        // MARK: 계층 2 — 연결성(컷 엣지 강제)

        private func propagateConnectivity(_ domains: inout [Set<Int>]) -> Step {
            // 양수가 될 수 있는 엣지(잠재 그래프)로도 전부 연결 못 하면 모순
            let potential = edges.indices.filter { domains[$0].max()! >= 1 }
            guard connectedAll(activeEdges: potential) else { return .contradiction }

            var changed = false
            for i in edges.indices where domains[i].contains(0) && domains[i].max()! >= 1 {
                // i를 빼도 잠재 그래프가 연결되면 i는 선택. 끊기면 i는 필수(컷 엣지) → 0 제거
                let withoutI = potential.filter { $0 != i }
                if !connectedAll(activeEdges: withoutI) {
                    domains[i].remove(0)
                    if domains[i].isEmpty { return .contradiction }
                    changed = true
                }
            }
            return changed ? .changed : .none
        }

        // MARK: 계층 3 — 가정법(귀류법)

        private func propagateHypothesis(_ domains: inout [Set<Int>]) -> Step {
            for i in edges.indices where domains[i].count > 1 {
                for value in domains[i].sorted() {
                    var trial = domains
                    trial[i] = [value]
                    if case .contradiction = solve(&trial, maxTechnique: .connectivity) {
                        domains[i].remove(value)
                        if domains[i].isEmpty { return .contradiction }
                        return .changed
                    }
                }
            }
            return .none
        }

        // MARK: 검증

        private func isValidSolution(_ domains: [Set<Int>]) -> Bool {
            var degree = [Int](repeating: 0, count: positions.count)
            for i in edges.indices {
                let v = domains[i].first!
                degree[islandIndex[edges[i].a]!] += v
                degree[islandIndex[edges[i].b]!] += v
            }
            for k in degree.indices where degree[k] != required[k] { return false }
            // 교차한 두 엣지가 동시에 양수면 무효
            for i in edges.indices where domains[i].first! > 0 {
                for j in crossing[i] where j > i && domains[j].first! > 0 { return false }
            }
            let active = edges.indices.filter { domains[$0].first! > 0 }
            return connectedAll(activeEdges: active)
        }

        /// 주어진 활성 엣지들만으로 모든 섬이 하나로 연결되는가.
        private func connectedAll(activeEdges: [Int]) -> Bool {
            guard positions.count > 1 else { return true }
            var adjacency = [[Int]](repeating: [], count: positions.count)
            for i in activeEdges {
                let a = islandIndex[edges[i].a]!, b = islandIndex[edges[i].b]!
                adjacency[a].append(b)
                adjacency[b].append(a)
            }
            var visited = Set<Int>([0])
            var queue = [0]
            while !queue.isEmpty {
                let current = queue.removeFirst()
                for next in adjacency[current] where visited.insert(next).inserted {
                    queue.append(next)
                }
            }
            return visited.count == positions.count
        }

        // MARK: 후보 엣지 (HashiSolver와 동일 규칙)

        /// 같은 행/열에서 인접한(사이에 다른 섬이 없는) 섬 쌍.
        static func candidateEdges(_ board: HashiBoard) -> [Edge] {
            var edges = [Edge]()
            let islands = board.islands
            for i in 0..<islands.count {
                for j in (i + 1)..<islands.count {
                    let a = islands[i].position
                    let b = islands[j].position
                    if a.row == b.row {
                        let lo = min(a.col, b.col), hi = max(a.col, b.col)
                        let between = islands.contains { $0.position.row == a.row && lo < $0.position.col && $0.position.col < hi }
                        if !between { edges.append(Edge(a: a, b: b, horizontal: true)) }
                    } else if a.col == b.col {
                        let lo = min(a.row, b.row), hi = max(a.row, b.row)
                        let between = islands.contains { $0.position.col == a.col && lo < $0.position.row && $0.position.row < hi }
                        if !between { edges.append(Edge(a: a, b: b, horizontal: false)) }
                    }
                }
            }
            return edges
        }

        static func edgesCross(_ p: Edge, _ q: Edge) -> Bool {
            guard p.horizontal != q.horizontal else { return false }
            let h = p.horizontal ? p : q
            let v = p.horizontal ? q : p
            let row = h.a.row
            let c1 = min(h.a.col, h.b.col), c2 = max(h.a.col, h.b.col)
            let col = v.a.col
            let r1 = min(v.a.row, v.b.row), r2 = max(v.a.row, v.b.row)
            return c1 < col && col < c2 && r1 < row && row < r2
        }
    }
}
