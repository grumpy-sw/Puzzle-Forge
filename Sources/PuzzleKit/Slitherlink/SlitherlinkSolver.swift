/// 슬리더링크 솔버. 해(단일 고리)를 `limit`개까지 센다.
///
/// 핵심은 **제약 전파(forced-move propagation)** 다 — 매 분기마다 확정 가능한 변을 끝까지 강제한 뒤
/// 남는 변만 탐색한다. 전파 규칙:
/// - 숫자 칸: 선 수가 숫자와 같으면 나머지는 X, 선+미정이 숫자와 같으면 나머지는 선.
/// - 점: 선 차수 2면 나머지 X, 차수 1인데 미정 변 하나면 그건 선, 차수 0인데 미정 하나면 X.
/// 모순(숫자 초과/부족, 차수 3↑, 꼬리)은 즉시 가지치기.
///
/// 작은 고리(서브투어)는 **끝점 잇기**로 막는다 — 같은 경로의 두 끝을 잇는 변은 열린 경로가
/// 그것 하나뿐일 때만 허용한다. 따라서 완성 시 선들은 항상 정확히 하나의 고리다.
///
/// 보드에 이미 그려진 변은 무시하고 단서만으로 푼다 — "유일해"는 단서가 정하는 성질이다.
public struct SlitherlinkSolver: PuzzleSolver {
    public init() {}

    public func solutionCount(_ board: SlitherlinkBoard, limit: Int) -> Int {
        Engine(board: board, limit: limit).run()
    }

    // MARK: - 내부 엔진 (가변 상태를 담는 참조 타입)

    private final class Engine {
        let n: Int
        let dotCols: Int
        let edgeCount: Int
        let limit: Int

        let edgeA: [Int]            // 변의 한쪽 점
        let edgeB: [Int]            // 변의 반대쪽 점
        let edgeClueCells: [[Int]]  // 변이 접하는 "숫자 있는" 칸 id
        let cellEdges: [[Int]]      // 칸 → 네 변 (모든 칸)
        let dotEdges: [[Int]]       // 점 → 접하는 변
        let clueTarget: [Int]       // 칸 → 숫자(없으면 -1)
        let dotTotal: [Int]         // 점 → 접하는 변 총수

        // 가변 상태
        var edgeState: [Int]        // 0 미정 / 1 선 / 2 X
        var cellLine: [Int]
        var cellUnknown: [Int]
        var deg: [Int]              // 점의 선 차수
        var dotUnknown: [Int]
        var link: [Int]             // 끝점 잇기: 경로의 반대쪽 끝
        var openPaths = 0
        var loopClosed = false
        var found = 0

        // undo 트레일
        var trail = [Int]()
        var linkTrail = [(Int, Int)]()

        // 전파 큐
        var queue = [Int]()
        var qHead = 0
        var inQueue: [Bool]

        init(board: SlitherlinkBoard, limit: Int) {
            let n = board.size
            let dotCols = n + 1
            self.n = n
            self.dotCols = dotCols
            self.limit = limit
            let dotCount = dotCols * dotCols
            func dot(_ r: Int, _ c: Int) -> Int { r * dotCols + c }
            func cid(_ r: Int, _ c: Int) -> Int { r * n + c }

            var clueTarget = [Int](repeating: -1, count: n * n)
            for clue in board.clues { clueTarget[cid(clue.position.row, clue.position.col)] = clue.count }
            self.clueTarget = clueTarget

            // 변 목록 + 인덱스
            var edgeA = [Int](), edgeB = [Int]()
            var hIndex = [[Int]](repeating: [Int](repeating: -1, count: n), count: n + 1)
            var vIndex = [[Int]](repeating: [Int](repeating: -1, count: n + 1), count: n)
            for r in 0...n {
                for c in 0..<n { hIndex[r][c] = edgeA.count; edgeA.append(dot(r, c)); edgeB.append(dot(r, c + 1)) }
            }
            for r in 0..<n {
                for c in 0...n { vIndex[r][c] = edgeA.count; edgeA.append(dot(r, c)); edgeB.append(dot(r + 1, c)) }
            }
            self.edgeA = edgeA; self.edgeB = edgeB
            self.edgeCount = edgeA.count

            // 칸 → 네 변, 변 → 접하는 숫자 칸
            var cellEdges = [[Int]](repeating: [], count: n * n)
            var edgeClueCells = [[Int]](repeating: [], count: edgeA.count)
            for r in 0..<n {
                for c in 0..<n {
                    let id = cid(r, c)
                    let es = [hIndex[r][c], hIndex[r + 1][c], vIndex[r][c], vIndex[r][c + 1]]
                    cellEdges[id] = es
                    if clueTarget[id] >= 0 {
                        for e in es { edgeClueCells[e].append(id) }
                    }
                }
            }
            self.cellEdges = cellEdges
            self.edgeClueCells = edgeClueCells

            // 점 → 변, 점별 변 총수
            var dotEdges = [[Int]](repeating: [], count: dotCount)
            for i in 0..<edgeA.count {
                dotEdges[edgeA[i]].append(i)
                dotEdges[edgeB[i]].append(i)
            }
            self.dotEdges = dotEdges
            self.dotTotal = dotEdges.map(\.count)

            self.edgeState = [Int](repeating: 0, count: edgeA.count)
            self.cellLine = [Int](repeating: 0, count: n * n)
            self.cellUnknown = (0..<n * n).map { clueTarget[$0] >= 0 ? 4 : 0 }
            self.deg = [Int](repeating: 0, count: dotCount)
            self.dotUnknown = dotTotal
            self.link = Array(0..<dotCount)
            self.inQueue = [Bool](repeating: false, count: n * n + dotCount)
        }

        func run() -> Int {
            // 초기 전파: 모든 숫자 칸 + 모든 점
            for id in 0..<n * n where clueTarget[id] >= 0 { enqueueCell(id) }
            for d in 0..<dotTotal.count { enqueueDot(d) }
            if !propagate() { return 0 }
            search()
            return found
        }

        // MARK: 큐

        private func enqueueCell(_ id: Int) {
            let q = id
            if !inQueue[q] { inQueue[q] = true; queue.append(q) }
        }
        private func enqueueDot(_ d: Int) {
            let q = n * n + d
            if !inQueue[q] { inQueue[q] = true; queue.append(q) }
        }

        // MARK: 결정 + 전파

        /// 변 e를 상태 s(1 선 / 2 X)로 확정. 모순이면 false.
        private func decide(_ e: Int, _ s: Int) -> Bool {
            if edgeState[e] != 0 { return edgeState[e] == s }

            let a = edgeA[e], b = edgeB[e]

            if s == 1 {
                let da = deg[a], db = deg[b]
                if da >= 2 || db >= 2 { return false }
                if loopClosed { return false }
                let samePath = da == 1 && db == 1 && link[a] == b
                if samePath && openPaths != 1 { return false }

                // 커밋
                edgeState[e] = 1
                trail.append(e)
                for id in edgeClueCells[e] { cellUnknown[id] -= 1; cellLine[id] += 1 }
                dotUnknown[a] -= 1; dotUnknown[b] -= 1
                deg[a] += 1; deg[b] += 1

                let fa = link[a], fb = link[b]
                if samePath {
                    loopClosed = true
                    openPaths -= 1
                } else if da == 0 && db == 0 {
                    openPaths += 1
                    setLink(a, b); setLink(b, a)
                } else if da == 0 {
                    setLink(a, fb); setLink(fb, a)
                } else if db == 0 {
                    setLink(b, fa); setLink(fa, b)
                } else {
                    setLink(fa, fb); setLink(fb, fa)
                    openPaths -= 1
                }
            } else {
                edgeState[e] = 2
                trail.append(e)
                for id in edgeClueCells[e] { cellUnknown[id] -= 1 }
                dotUnknown[a] -= 1; dotUnknown[b] -= 1
            }

            // 영향받은 칸·점 재검토 예약
            for id in edgeClueCells[e] { enqueueCell(id) }
            enqueueDot(a); enqueueDot(b)
            return true
        }

        private func setLink(_ d: Int, _ v: Int) {
            linkTrail.append((d, link[d]))
            link[d] = v
        }

        /// 큐가 빌 때까지 확정 추론을 전파. 모순이면 false.
        private func propagate() -> Bool {
            while qHead < queue.count {
                let item = queue[qHead]; qHead += 1
                inQueue[item] = false
                if item < n * n {
                    if !checkCell(item) { drainQueue(); return false }
                } else {
                    if !checkDot(item - n * n) { drainQueue(); return false }
                }
            }
            drainQueue()
            return true
        }

        private func drainQueue() {
            while qHead < queue.count { inQueue[queue[qHead]] = false; qHead += 1 }
            queue.removeAll(keepingCapacity: true)
            qHead = 0
        }

        private func checkCell(_ id: Int) -> Bool {
            let t = clueTarget[id]
            if t < 0 { return true }
            let L = cellLine[id], U = cellUnknown[id]
            if L > t { return false }
            if L + U < t { return false }
            guard U > 0 else { return true }
            if L == t {
                for e in cellEdges[id] where edgeState[e] == 0 { if !decide(e, 2) { return false } }
            } else if L + U == t {
                for e in cellEdges[id] where edgeState[e] == 0 { if !decide(e, 1) { return false } }
            }
            return true
        }

        private func checkDot(_ d: Int) -> Bool {
            let L = deg[d], U = dotUnknown[d]
            if L > 2 { return false }
            if L == 2 {
                if U > 0 { for e in dotEdges[d] where edgeState[e] == 0 { if !decide(e, 2) { return false } } }
            } else if L == 1 {
                if U == 0 { return false }            // 꼬리 — 차수 1로 끝날 수 없음
                if U == 1 { for e in dotEdges[d] where edgeState[e] == 0 { if !decide(e, 1) { return false } } }
            } else { // L == 0
                if U == 1 { for e in dotEdges[d] where edgeState[e] == 0 { if !decide(e, 2) { return false } } }
            }
            return true
        }

        // MARK: 탐색

        private func search() {
            if found >= limit { return }
            let e = branchEdge()
            if e < 0 {
                // 전 변 확정 — 선이 있으면(loopClosed) 단일 고리 보장 → 해
                if loopClosed { found += 1 }
                return
            }
            for s in [1, 2] {
                let trailMark = trail.count
                let linkMark = linkTrail.count
                let savedOpen = openPaths
                let savedClosed = loopClosed
                if decide(e, s), propagate() {
                    search()
                }
                undo(trailMark: trailMark, linkMark: linkMark, openPaths: savedOpen, loopClosed: savedClosed)
                if found >= limit { return }
            }
        }

        /// 분기할 미정 변: 가능하면 기존 경로 끝(차수 1)에 붙은 변을 골라 고리를 빨리 키운다.
        private func branchEdge() -> Int {
            var firstUnknown = -1
            for e in 0..<edgeCount where edgeState[e] == 0 {
                if firstUnknown < 0 { firstUnknown = e }
                if deg[edgeA[e]] == 1 || deg[edgeB[e]] == 1 { return e }
            }
            return firstUnknown
        }

        private func undo(trailMark: Int, linkMark: Int, openPaths: Int, loopClosed: Bool) {
            while trail.count > trailMark {
                let e = trail.removeLast()
                let s = edgeState[e]
                edgeState[e] = 0
                let a = edgeA[e], b = edgeB[e]
                for id in edgeClueCells[e] { cellUnknown[id] += 1; if s == 1 { cellLine[id] -= 1 } }
                dotUnknown[a] += 1; dotUnknown[b] += 1
                if s == 1 { deg[a] -= 1; deg[b] -= 1 }
            }
            while linkTrail.count > linkMark {
                let (d, old) = linkTrail.removeLast()
                link[d] = old
            }
            self.openPaths = openPaths
            self.loopClosed = loopClosed
        }
    }
}
