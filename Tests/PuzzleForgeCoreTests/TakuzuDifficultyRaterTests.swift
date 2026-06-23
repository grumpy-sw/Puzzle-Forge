import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct TakuzuDifficultyRaterTests {
    let rater = TakuzuDifficultyRater()
    let solver = TakuzuSolver()
    let engine = TakuzuEngine()

    /// 보드의 임의의 완성 해를 백트래킹으로 하나 찾는다 (테스트 픽스처 생성용).
    private func anyCompletion(of board: TakuzuBoard) -> TakuzuBoard {
        var b = board
        func search() -> Bool {
            guard engine.conflictPositions(in: b).isEmpty else { return false }
            var empty: GridPosition?
            outer: for r in 0..<b.size {
                for c in 0..<b.size where b.cells[r][c] == .empty {
                    empty = GridPosition(row: r, col: c); break outer
                }
            }
            guard let pos = empty else { return engine.isComplete(b) }
            for value in [TakuzuBoard.Cell.zero, .one] {
                b[pos] = value
                if search() { return true }
            }
            b[pos] = .empty
            return false
        }
        _ = search()
        return b
    }

    // MARK: - 계층 분류

    /// 빈칸 없이 완성된 보드는 추론이 필요 없으므로 easy.
    @Test
    func fullySolvedBoardIsEasy() {
        var rng = SeededGenerator(seed: 3)
        let puzzle = TakuzuGenerator(size: 6).generate(difficulty: .easy, using: &rng)
        let solved = anyCompletion(of: puzzle)
        #expect(engine.isComplete(solved))   // 픽스처 자체 검증
        #expect(rater.rate(solved) == .easy)
    }

    /// 완성 해에서 칸 하나만 비우면 개수 완성(국소 규칙)으로 끝나므로 easy.
    @Test
    func singleEmptyCellRatesEasy() {
        var rng = SeededGenerator(seed: 8)
        let puzzle = TakuzuGenerator(size: 6).generate(difficulty: .easy, using: &rng)
        let solved = anyCompletion(of: puzzle)
        #expect(engine.isComplete(solved))

        var lines = [String]()
        for r in 0..<solved.size {
            lines.append(String((0..<solved.size).map { c in solved.cells[r][c] == .zero ? "0" : "1" }))
        }
        // (0,0) 한 칸만 빈 보드
        var chars = Array(lines[0]); chars[0] = "."; lines[0] = String(chars)
        let board = TakuzuBoard(lines: lines)
        #expect(solver.hasUniqueSolution(board))
        #expect(rater.rate(board) == .easy)
    }

    /// 측정 결과는 단조적이다: 같은 해에서 단서가 많을수록(쉬울수록) 난이도가 더 어렵지 않다.
    @Test
    func ratingIsMonotonicInClues() {
        let generator = TakuzuGenerator(size: 6)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let easy = generator.generate(difficulty: .easy, using: &rng)
            var rng2 = SeededGenerator(seed: seed)
            let hard = generator.generate(difficulty: .hard, using: &rng2)
            #expect(hardness(rater.rate(easy)) <= hardness(rater.rate(hard)),
                    "seed \(seed): easy가 hard보다 어렵게 측정됨")
        }
    }

    // MARK: - 생성기 연동: 요청 난이도 == 측정 난이도

    /// 생성기가 easy 목표를 달성하면 측정값이 정확히 easy다 (단서 복원으로 거의 항상 도달 가능).
    @Test
    func generatorReachesEasy() {
        let generator = TakuzuGenerator(size: 6)
        var matches = 0
        for seed in UInt64(1)...12 {
            var rng = SeededGenerator(seed: seed)
            let easy = generator.generate(difficulty: .easy, using: &rng)
            #expect(solver.hasUniqueSolution(easy))
            if rater.rate(easy) == .easy { matches += 1 }
        }
        #expect(matches >= 10, "easy 난이도 일치 \(matches)/12")
    }

    /// 난이도 측정은 모든 난이도 입력에서 항상 종료된다(무한 루프/크래시 없음).
    @Test
    func ratingTerminatesOnAllDifficulties() {
        let generator = TakuzuGenerator(size: 6)
        for difficulty in Difficulty.allCases {
            var rng = SeededGenerator(seed: 55)
            let board = generator.generate(difficulty: difficulty, using: &rng)
            _ = rater.rate(board)
            #expect(solver.hasUniqueSolution(board))
        }
    }

    private func hardness(_ d: Difficulty?) -> Int {
        switch d { case .none: 3; case .hard: 2; case .medium: 1; case .easy: 0 }
    }
}
