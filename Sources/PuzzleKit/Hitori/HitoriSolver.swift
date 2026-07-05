/// Hitori 해 카운터. 엔진의 완료 판정과 같은 의미론으로 유효한 칠하기 배치의 수를 센다:
///  1. 흰 칸 숫자가 각 행·열에서 중복 없음,
///  2. 칠한 칸끼리 가로·세로 비인접,
///  3. 흰 칸 전체가 하나로 연결.
/// 생성기의 **유일해** 검증에 쓴다.
///
/// ⚠️ 규칙상 "숫자가 유일한 칸"도 칠할 수 있다(칠한다고 중복이 생기진 않으므로).
/// 따라서 유일해 퍼즐이 되려면 정답의 모든 흰 칸이 "더 칠할 수 없는" 상태여야 한다 —
/// 칠한 칸에 인접했거나, 칠하면 흰 칸이 끊기는 위치. 이 성질은 생성기가 재시도로 강제한다.
///
/// **전파 + 백트래킹**:
///  - 칠함 확정 → 상하좌우는 흰 칸(규칙 2).
///  - 흰 칸 확정 → 같은 행/열의 같은 숫자 칸은 전부 칠함(규칙 1).
///  - 전파가 멎을 때마다 "흰∪미정" 그래프에서 흰 칸이 한 성분에 있는지 검사(규칙 3 가지치기).
///  - 분기: 같은 행/열에 같은 숫자가 있는(중복 그룹) 미정 칸 우선 — 전파가 크게 번진다.
///
/// 이미 놓인 마크는 고정 제약으로 존중한다: `shaded`=칠함 확정, `circle`=흰 칸 확정,
/// `normal`=미정. (빈 보드는 전부 미정 — 생성 검증의 일반 경로.)
public struct HitoriSolver: PuzzleSolver {
    public init() {}

    public func solutionCount(_ board: HitoriBoard, limit: Int) -> Int {
        Worker(board: board).count(limit: limit)
    }

    private final class Worker {
        let n: Int
        let cellCount: Int
        let numbers: [Int]          // 평탄화한 숫자
        let neighbors: [[Int]]      // 셀 → 상하좌우
        let samePeers: [[Int]]      // 셀 → 같은 행/열의 같은 숫자 칸들
        var state: [Int]            // 0 미정 / 1 흰 / 2 칠함
        var found = 0
        var limit = 2
        var trail = [Int]()         // 확정한 셀 (undo용)

        init(board: HitoriBoard) {
            let n = board.size
            self.n = n
            self.cellCount = n * n
            var numbers = [Int](repeating: 0, count: n * n)
            for r in 0..<n { for c in 0..<n { numbers[r * n + c] = board.numbers[r][c] } }
            self.numbers = numbers

            var neighbors = [[Int]](repeating: [], count: n * n)
            var samePeers = [[Int]](repeating: [], count: n * n)
            for r in 0..<n {
                for c in 0..<n {
                    let cell = r * n + c
                    if r > 0 { neighbors[cell].append(cell - n) }
                    if r < n - 1 { neighbors[cell].append(cell + n) }
                    if c > 0 { neighbors[cell].append(cell - 1) }
                    if c < n - 1 { neighbors[cell].append(cell + 1) }
                    for c2 in 0..<n where c2 != c && numbers[r * n + c2] == numbers[cell] {
                        samePeers[cell].append(r * n + c2)
                    }
                    for r2 in 0..<n where r2 != r && numbers[r2 * n + c] == numbers[cell] {
                        samePeers[cell].append(r2 * n + c)
                    }
                }
            }
            self.neighbors = neighbors
            self.samePeers = samePeers

            // 이미 놓인 마크는 고정 제약 — count()에서 전파와 함께 적용한다.
            var initialFixed = [(cell: Int, state: Int)]()
            for r in 0..<n {
                for c in 0..<n {
                    switch board.marks[r][c] {
                    case .shaded: initialFixed.append((r * n + c, 2))
                    case .circle: initialFixed.append((r * n + c, 1))
                    case .normal: break
                    }
                }
            }
            self.initialFixed = initialFixed
            self.state = [Int](repeating: 0, count: n * n)
        }

        /// (cell, 상태) 고정 목록 — 보드에 이미 놓인 shaded/circle 마크.
        let initialFixed: [(cell: Int, state: Int)]

        func count(limit: Int) -> Int {
            self.limit = limit
            // 고정 마크를 전파와 함께 적용 — 모순이면 해 0.
            for (cell, want) in initialFixed {
                if !assign(cell, want) { return 0 }
            }
            guard whitesStillConnected() else { return 0 }
            search()
            return found
        }

        // MARK: - 확정 + 전파

        /// 셀을 상태 s(1 흰 / 2 칠함)로 확정하고 결과를 전파한다. 모순이면 false.
        private func assign(_ cell: Int, _ s: Int) -> Bool {
            if state[cell] != 0 { return state[cell] == s }
            state[cell] = s
            trail.append(cell)

            if s == 2 {
                // 규칙 2: 이웃은 흰 칸. / 칠한 이웃이 이미 있으면 모순(assign이 잡는다).
                for nb in neighbors[cell] where !assign(nb, 1) { return false }
            } else {
                // 규칙 1: 같은 행/열의 같은 숫자는 전부 칠함.
                for peer in samePeers[cell] where !assign(peer, 2) { return false }
            }
            return true
        }

        /// 흰 칸들이 "흰∪미정" 그래프에서 한 성분에 있는가 (규칙 3의 안전한 가지치기).
        private func whitesStillConnected() -> Bool {
            var start = -1
            var whiteCount = 0
            for cell in 0..<cellCount where state[cell] == 1 {
                whiteCount += 1
                if start < 0 { start = cell }
            }
            if whiteCount == 0 { return true }  // 아직 흰 칸이 없으면 판단 유보

            var visited = [Bool](repeating: false, count: cellCount)
            var stack = [start]
            visited[start] = true
            var reachedWhites = 0
            while let cell = stack.popLast() {
                if state[cell] == 1 { reachedWhites += 1 }
                for nb in neighbors[cell] where !visited[nb] && state[nb] != 2 {
                    visited[nb] = true
                    stack.append(nb)
                }
            }
            return reachedWhites == whiteCount
        }

        /// 리프 검증: 흰 칸 전체가 하나로 연결 (규칙 1·2는 전파가 이미 보장).
        private func whitesFullyConnected() -> Bool {
            var start = -1
            var whiteCount = 0
            for cell in 0..<cellCount where state[cell] == 1 {
                whiteCount += 1
                if start < 0 { start = cell }
            }
            if whiteCount == 0 { return false }  // 전부 칠한 보드는 해가 아니다(엔진과 동일)

            var visited = [Bool](repeating: false, count: cellCount)
            var stack = [start]
            visited[start] = true
            var reached = 1
            while let cell = stack.popLast() {
                for nb in neighbors[cell] where !visited[nb] && state[nb] == 1 {
                    visited[nb] = true
                    reached += 1
                    stack.append(nb)
                }
            }
            return reached == whiteCount
        }

        // MARK: - 탐색

        /// 분기할 미정 셀: 중복 그룹(같은 행/열에 같은 숫자가 있는) 셀 우선 — 전파가 크다.
        private func branchCell() -> Int {
            var fallback = -1
            for cell in 0..<cellCount where state[cell] == 0 {
                if !samePeers[cell].isEmpty { return cell }
                if fallback < 0 { fallback = cell }
            }
            return fallback
        }

        private func search() {
            if found >= limit { return }
            let cell = branchCell()
            if cell < 0 {
                if whitesFullyConnected() { found += 1 }
                return
            }
            for s in [2, 1] {
                let mark = trail.count
                if assign(cell, s), whitesStillConnected() {
                    search()
                }
                while trail.count > mark { state[trail.removeLast()] = 0 }
                if found >= limit { return }
            }
        }
    }
}
