import PuzzleKit

/// 슬리더링크 생성기.
///
/// ① 격자 칸을 "안/밖"으로 무작위 분할(안쪽 영역을 점진 성장)한다 → 그 경계가 곧 고리다.
/// ② 경계가 **단일 고리**(모든 점 차수 0/2, 하나로 연결)인지 엔진으로 검증한다.
/// ③ 각 칸의 숫자를 경계 변 수에서 역산해 전체 단서 보드를 만든다(구성상 이 고리를 만족).
/// ④ 솔버로 유일해 확인 → 단서를 무작위로 제거하며 유일해가 유지되는 동안만 줄인다.
///
/// 난이도의 1차 축은 보드 크기다. 보조 노브 `clueFloorFraction`은 "남길 단서 비율 하한"으로,
/// 쉬운 티어는 단서를 더 많이 남겨(촘촘) 체감 난이도를 낮춘다.
public struct SlitherlinkGenerator: PuzzleGenerator {
    private let solver = SlitherlinkSolver()
    private let engine = SlitherlinkEngine()
    public let size: Int
    private let clueFloorFraction: Double
    private let maxAttempts: Int

    public init(size: Int = 5, clueFloorFraction: Double = 0.3, maxAttempts: Int = 400) {
        self.size = size
        self.clueFloorFraction = clueFloorFraction
        self.maxAttempts = maxAttempts
    }

    public func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> SlitherlinkBoard {
        var fallback: SlitherlinkBoard?
        for _ in 0..<maxAttempts {
            guard let full = buildFullClueBoard(using: &rng) else { continue }
            guard solver.hasUniqueSolution(full) else { continue }
            let reduced = removeClues(from: full, using: &rng)
            fallback = reduced
            return reduced
        }
        return fallback ?? SlitherlinkBoard(size: size, clues: [])
    }

    // MARK: - 안쪽 영역 → 단일 고리 → 전체 단서

    /// 무작위 안쪽 영역을 키워 단일 고리가 되면 그 고리에서 전체 단서 보드를 만든다.
    private func buildFullClueBoard(using rng: inout SeededGenerator) -> SlitherlinkBoard? {
        let n = size
        let cellCount = n * n

        // 목표 크기: 전체의 30~60% (양 극단은 피해 의미 있는 고리가 나오게)
        let lo = max(1, cellCount * 3 / 10)
        let hi = max(lo + 1, cellCount * 6 / 10)
        let target = Int.random(in: lo...hi, using: &rng)

        var inside = Set<Int>()
        var insideList = [Int]()
        func id(_ r: Int, _ c: Int) -> Int { r * n + c }

        let seed = Int.random(in: 0..<cellCount, using: &rng)
        inside.insert(seed); insideList.append(seed)

        let dirs = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        var guardCount = 0
        while inside.count < target && guardCount < cellCount * 20 {
            guardCount += 1
            // 안쪽 영역에 직교로 인접한 바깥 칸들 중 하나를 무작위로 추가 (결정적: 정렬 후 셔플)
            var frontier = Set<Int>()
            for cell in insideList {
                let r = cell / n, c = cell % n
                for (dr, dc) in dirs {
                    let nr = r + dr, nc = c + dc
                    guard (0..<n).contains(nr), (0..<n).contains(nc) else { continue }
                    let nid = id(nr, nc)
                    if !inside.contains(nid) { frontier.insert(nid) }
                }
            }
            guard let pick = frontier.sorted().shuffled(using: &rng).first else { break }
            inside.insert(pick); insideList.append(pick)
        }

        func isInside(_ r: Int, _ c: Int) -> Bool {
            guard (0..<n).contains(r), (0..<n).contains(c) else { return false }
            return inside.contains(id(r, c))
        }

        // 경계 변 → 선
        var horizontal = [[SlitherlinkBoard.EdgeState]](
            repeating: [SlitherlinkBoard.EdgeState](repeating: .empty, count: n), count: n + 1)
        var vertical = [[SlitherlinkBoard.EdgeState]](
            repeating: [SlitherlinkBoard.EdgeState](repeating: .empty, count: n + 1), count: n)
        for r in 0...n {
            for c in 0..<n where isInside(r - 1, c) != isInside(r, c) {
                horizontal[r][c] = .line
            }
        }
        for r in 0..<n {
            for c in 0...n where isInside(r, c - 1) != isInside(r, c) {
                vertical[r][c] = .line
            }
        }

        // 전체 단서(칸별 경계 변 수)
        var clues = [SlitherlinkBoard.Clue]()
        for r in 0..<n {
            for c in 0..<n {
                var count = 0
                for (dr, dc) in dirs where isInside(r, c) != isInside(r + dr, c + dc) { count += 1 }
                clues.append(.init(position: .init(row: r, col: c), count: count))
            }
        }

        let board = SlitherlinkBoard(size: n, clues: clues, horizontal: horizontal, vertical: vertical)
        // 그린 고리가 단일 폐곡선이고 모든 단서를 만족하면 완성 판정이 참 → 유효
        guard engine.isComplete(board) else { return nil }

        // 단서만 남기고 변은 비운 보드를 돌려준다 (플레이용)
        return SlitherlinkBoard(size: n, clues: clues)
    }

    // MARK: - 단서 솎기

    /// 단서를 무작위 순서로 제거하며 유일해가 유지되는 동안만 줄인다 (하한 비율까지).
    private func removeClues(from board: SlitherlinkBoard, using rng: inout SeededGenerator) -> SlitherlinkBoard {
        let floor = Int((clueFloorFraction * Double(size * size)).rounded(.up))
        var clues = board.clues
        let order = clues.indices.shuffled(using: &rng)
        var removed = Set<Int>()

        for idx in order {
            if clues.count - removed.count <= floor { break }
            var trial = [SlitherlinkBoard.Clue]()
            for (i, clue) in clues.enumerated() where i != idx && !removed.contains(i) {
                trial.append(clue)
            }
            let candidate = SlitherlinkBoard(size: board.size, clues: trial)
            if solver.hasUniqueSolution(candidate) {
                removed.insert(idx)
            }
        }

        clues = clues.enumerated().filter { !removed.contains($0.offset) }.map(\.element)
        return SlitherlinkBoard(size: board.size, clues: clues)
    }
}
