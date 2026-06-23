import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct ShikakuDifficultyRaterTests {
    let rater = ShikakuDifficultyRater()
    let solver = ShikakuSolver()

    // MARK: - 계층 분류

    /// 모든 칸이 넓이 1 단서인 보드 → 단서마다 후보가 하나뿐 → 단일 후보 확정만으로 풀림 → easy.
    @Test
    func allUnitCluesRateEasy() {
        var clues = [ShikakuBoard.Clue]()
        for r in 0..<3 { for c in 0..<3 {
            clues.append(ShikakuBoard.Clue(position: GridPosition(row: r, col: c), area: 1))
        } }
        let board = ShikakuBoard(size: 3, clues: clues)
        #expect(solver.hasUniqueSolution(board))
        #expect(rater.rate(board) == .easy)
    }

    // MARK: - 생성기 연동

    /// 유일해를 가진 생성 퍼즐은 (단일 가정법까지 동원하면) 측정 가능해야 한다 = rate != nil.
    @Test
    func uniqueGeneratedPuzzlesAreRatable() {
        let generator = ShikakuGenerator(size: 6)
        for difficulty in Difficulty.allCases {
            for seed in UInt64(1)...8 {
                var rng = SeededGenerator(seed: seed)
                let board = generator.generate(difficulty: difficulty, using: &rng)
                guard solver.hasUniqueSolution(board) else { continue }
                #expect(rater.rate(board) != nil,
                        "difficulty \(difficulty) seed \(seed): 유일해인데 측정 불가")
            }
        }
    }

    /// 난이도 측정은 모든 입력에서 항상 종료된다(무한 루프/크래시 없음).
    @Test
    func ratingTerminates() {
        let generator = ShikakuGenerator(size: 6)
        for difficulty in Difficulty.allCases {
            for seed in UInt64(10)...15 {
                var rng = SeededGenerator(seed: seed)
                let board = generator.generate(difficulty: difficulty, using: &rng)
                _ = rater.rate(board)
            }
        }
    }

    /// 측정된 난이도는 항상 정의된 세 단계 중 하나로 매핑된다.
    @Test
    func rateMapsToKnownDifficulty() {
        let generator = ShikakuGenerator(size: 6)
        var rng = SeededGenerator(seed: 21)
        let board = generator.generate(difficulty: .medium, using: &rng)
        if let rating = rater.rate(board) {
            #expect([.easy, .medium, .hard].contains(rating))
        }
    }
}
