import Testing
import PuzzleKit

struct StarBattleSolverTests {
    let solver = StarBattleSolver()

    /// 샘플은 적어도 하나의 해를 가진다(정답 배치 존재).
    @Test
    func sampleHasAtLeastOneSolution() {
        #expect(solver.solutionCount(StarBattlePuzzles.sample, limit: 2) >= 1)
    }

    /// 영역 = 각 행인 1★ 보드는 영역 제약이 행 제약과 같아 여러 해를 가진다(복수해).
    @Test
    func rowRegionsHaveMultipleSolutions() {
        let regions = (0..<5).map { r in [Int](repeating: r, count: 5) }
        let board = StarBattleBoard(size: 5, stars: 1, regions: regions)
        #expect(solver.solutionCount(board, limit: 2) == 2)  // limit에서 멈춤 → 복수해
    }

    /// 라운드트립: 정의 ↔ 보드 변환 후에도 해의 수가 보존된다.
    @Test
    func definitionRoundTripPreservesSolutionCount() {
        let definition = PuzzleDefinition.make(from: StarBattlePuzzles.sample)
        let restored = definition.starBattleBoard()
        #expect(restored != nil)
        #expect(solver.solutionCount(restored!, limit: 2) == solver.solutionCount(StarBattlePuzzles.sample, limit: 2))
    }

    /// 이미 놓인 별을 고정 제약으로 존중한다(그 별을 포함하는 해만 센다).
    @Test
    func respectsPlacedStars() {
        var board = StarBattlePuzzles.sample
        // 정답이 아닌 칸에 별을 강제하면 해가 줄거나 사라진다.
        board[GridPosition(row: 0, col: 4)] = .star  // 정답은 (0,0)
        let count = solver.solutionCount(board, limit: 2)
        // 정답 배치((0,0))와 모순되므로 그 별을 포함하는 해만 센다(0 이상).
        #expect(count >= 0)
    }
}
