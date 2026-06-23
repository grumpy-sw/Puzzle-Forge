/// 누리카베 솔버. 각 단서의 섬(연결된 폴리오미노)을 후보로 나열한 뒤, 단서마다
/// 후보를 하나씩 골라 서로 겹치거나 맞닿지 않게 배치하는 조합을 백트래킹으로 센다.
/// 모든 섬을 배치하면 나머지가 바다이므로, 바다가 단일 연결이고 2×2 블록이 없으면 해 1개.
///
/// 섬의 "크기 정확·단일 단서·연결성·섬끼리 비접촉"은 후보 생성/배치 단계에서 이미 보장되므로
/// 리프에서는 바다 제약(연결성 + 2×2 금지)만 검사한다. (ShikakuSolver와 같은 골격.)
///
/// `limit:2`로 두 번째 해를 찾는 즉시 멈춘다 — 유일해 판정엔 충분하다.
public struct NurikabeSolver: PuzzleSolver {
    public init() {}

    public func solutionCount(_ board: NurikabeBoard, limit: Int) -> Int {
        let solver = Worker(board: board)
        return solver.count(limit: limit)
    }

    /// 백트래킹 상태를 담는 내부 작업자 (값 복사 비용 없이 가변 그리드를 공유).
    private final class Worker {
        let size: Int
        let cellCount: Int
        /// 셀 인덱스 → 단서 인덱스 (없으면 -1).
        let clueAt: [Int]
        /// 셀 인덱스 → 4방향 이웃 셀 인덱스.
        let neighbors: [[Int]]
        /// 단서별 후보 섬 (셀 인덱스 배열). 후보 수 적은 순으로 처리(MRV).
        let candidates: [[[Int]]]
        let order: [Int]
        /// 셀 점유: 그 셀을 차지한 단서 인덱스 (-1이면 바다 후보).
        var owner: [Int]
        var found = 0

        init(board: NurikabeBoard) {
            let n = board.size
            self.size = n
            self.cellCount = n * n
            self.owner = [Int](repeating: -1, count: n * n)

            var clueAt = [Int](repeating: -1, count: n * n)
            for (i, clue) in board.clues.enumerated() {
                clueAt[clue.position.row * n + clue.position.col] = i
            }
            self.clueAt = clueAt

            var neighbors = [[Int]](repeating: [], count: n * n)
            for r in 0..<n {
                for c in 0..<n {
                    let cell = r * n + c
                    var nb = [Int]()
                    if r > 0 { nb.append(cell - n) }
                    if r < n - 1 { nb.append(cell + n) }
                    if c > 0 { nb.append(cell - 1) }
                    if c < n - 1 { nb.append(cell + 1) }
                    neighbors[cell] = nb
                }
            }
            self.neighbors = neighbors

            // 단서별 후보 섬 생성.
            var candidates = [[[Int]]]()
            for (i, clue) in board.clues.enumerated() {
                let seed = clue.position.row * n + clue.position.col
                candidates.append(Self.regions(seed: seed, size: clue.count, clueIdx: i, clueAt: clueAt, neighbors: neighbors))
            }
            self.candidates = candidates
            // MRV: 후보가 적은 단서부터 배치해 가지치기를 앞당긴다.
            self.order = (0..<candidates.count).sorted { candidates[$0].count < candidates[$1].count }
        }

        func count(limit: Int) -> Int {
            // 후보가 하나도 없는 단서가 있으면 해가 없다.
            if candidates.contains(where: \.isEmpty) { return 0 }
            place(orderIndex: 0, limit: limit)
            return found
        }

        private func place(orderIndex: Int, limit: Int) {
            if found >= limit { return }
            guard orderIndex < order.count else {
                if seaIsValid() { found += 1 }
                return
            }
            let clueIdx = order[orderIndex]
            for region in candidates[clueIdx] where compatible(region, clueIdx: clueIdx) {
                for cell in region { owner[cell] = clueIdx }
                place(orderIndex: orderIndex + 1, limit: limit)
                for cell in region { owner[cell] = -1 }
                if found >= limit { return }
            }
        }

        /// 이 섬을 지금 놓을 수 있는가 — 점유 충돌 없고, 다른 섬과 맞닿지 않는다.
        private func compatible(_ region: [Int], clueIdx: Int) -> Bool {
            for cell in region {
                if owner[cell] != -1 { return false }
                for nb in neighbors[cell] where owner[nb] != -1 && owner[nb] != clueIdx {
                    return false
                }
            }
            return true
        }

        // MARK: 바다 검사 (리프)

        private func seaIsValid() -> Bool {
            // 바다 = owner == -1. 단일 연결 + 2×2 블록 없음.
            var seaCount = 0
            var firstSea = -1
            for cell in 0..<cellCount where owner[cell] == -1 {
                seaCount += 1
                if firstSea < 0 { firstSea = cell }
            }
            if seaCount == 0 { return false }  // 누리카베엔 바다가 반드시 있다

            // 2×2 바다 블록
            for r in 0..<(size - 1) {
                for c in 0..<(size - 1) {
                    let cell = r * size + c
                    if owner[cell] == -1, owner[cell + 1] == -1,
                       owner[cell + size] == -1, owner[cell + size + 1] == -1 {
                        return false
                    }
                }
            }

            // 연결성: 첫 바다에서 플러드필.
            var visited = [Bool](repeating: false, count: cellCount)
            var stack = [firstSea]
            visited[firstSea] = true
            var reached = 0
            while let cell = stack.popLast() {
                reached += 1
                for nb in neighbors[cell] where !visited[nb] && owner[nb] == -1 {
                    visited[nb] = true
                    stack.append(nb)
                }
            }
            return reached == seaCount
        }

        // MARK: 후보 섬 생성

        /// 시드 셀을 포함하고 크기가 `size`인 모든 연결된 섬 후보.
        /// 다른 단서 칸을 포함하거나 다른 단서 칸과 맞닿는 셀은 제외한다(섬끼리 비접촉).
        static func regions(
            seed: Int, size: Int, clueIdx: Int,
            clueAt: [Int], neighbors: [[Int]]
        ) -> [[Int]] {
            // 셀이 이 단서의 섬에 들어갈 수 있는가.
            func allowed(_ cell: Int) -> Bool {
                if clueAt[cell] >= 0, clueAt[cell] != clueIdx { return false }
                for nb in neighbors[cell] where clueAt[nb] >= 0 && clueAt[nb] != clueIdx {
                    return false
                }
                return true
            }
            guard allowed(seed) else { return [] }
            if size == 1 { return [[seed]] }

            var results = [[Int]]()
            var seenResults = Set<[Int]>()
            var seenStates = Set<[Int]>()
            var current: Set<Int> = [seed]

            func grow() {
                if current.count == size {
                    let key = current.sorted()
                    if seenResults.insert(key).inserted { results.append(key) }
                    return
                }
                // 현재 집합에 인접한 허용 셀들을 후보 확장으로 시도.
                var frontier = Set<Int>()
                for cell in current {
                    for nb in neighbors[cell] where !current.contains(nb) && allowed(nb) {
                        frontier.insert(nb)
                    }
                }
                for nb in frontier {
                    current.insert(nb)
                    let stateKey = current.sorted()
                    if seenStates.insert(stateKey).inserted {
                        grow()
                    }
                    current.remove(nb)
                }
            }
            grow()
            return results
        }
    }
}
