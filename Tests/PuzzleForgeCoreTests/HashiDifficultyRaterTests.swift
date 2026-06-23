import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct HashiDifficultyRaterTests {
    let rater = HashiDifficultyRater()
    let solver = HashiSolver()

    // MARK: - 계층 분류

    /// 두 섬이 각각 2를 요구하면 사이 다리는 2로 확정 → 차수 전파만으로 풀림 → easy.
    @Test
    func forcedTwoIslandBoardRatesEasy() {
        let board = HashiBoard(size: 3, islands: [
            HashiBoard.Island(position: GridPosition(row: 0, col: 0), required: 2),
            HashiBoard.Island(position: GridPosition(row: 0, col: 2), required: 2),
        ])
        #expect(solver.hasUniqueSolution(board))
        #expect(rater.rate(board) == .easy)
    }

    /// 네 섬이 정사각 배치로 각 2를 요구하는 링. 차수만으론 각 변이 0/1/2 모두 가능해 결정 못 하고
    /// (둘레 다리 각 1만 연결된 유일해), 컷 엣지도 없다(4-사이클은 한 변을 빼도 연결).
    /// "한 변을 2로 하면 끊긴다"는 차수×연결성 상호작용 추론이 필요 → hard.
    @Test
    func squareRingRequiresHypothesis() {
        let board = HashiBoard(size: 4, islands: [
            HashiBoard.Island(position: GridPosition(row: 0, col: 0), required: 2),
            HashiBoard.Island(position: GridPosition(row: 0, col: 3), required: 2),
            HashiBoard.Island(position: GridPosition(row: 3, col: 0), required: 2),
            HashiBoard.Island(position: GridPosition(row: 3, col: 3), required: 2),
        ])
        #expect(solver.hasUniqueSolution(board))
        #expect(rater.rate(board) == .hard)
    }

    /// 컷 엣지가 있는 배치: 가운데 섬을 거쳐야만 연결되는 일자 배치는 연결성(컷 엣지) 계층으로 풀린다.
    /// 끝 섬(필요 1)–가운데(필요 2)–끝 섬(필요 1): 가운데를 빼면 양 끝이 고립 → 두 다리 모두 필수.
    @Test
    func lineThroughCenterUsesConnectivityOrLess() {
        let board = HashiBoard(size: 5, islands: [
            HashiBoard.Island(position: GridPosition(row: 2, col: 0), required: 1),
            HashiBoard.Island(position: GridPosition(row: 2, col: 2), required: 2),
            HashiBoard.Island(position: GridPosition(row: 2, col: 4), required: 1),
        ])
        #expect(solver.hasUniqueSolution(board))
        // 각 끝 섬은 인접 엣지가 1개뿐이라 차수 전파만으로도 1로 확정된다 → easy.
        #expect(rater.rate(board) == .easy)
    }

    // MARK: - 생성기 연동

    /// 유일해를 가진 생성 퍼즐은 (단일 가정법까지 동원하면) 측정 가능해야 한다 = rate != nil.
    @Test
    func uniqueGeneratedPuzzlesAreRatable() {
        let generator = HashiGenerator(size: 7)
        for seed in UInt64(1)...12 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            guard solver.hasUniqueSolution(board) else { continue }
            #expect(rater.rate(board) != nil, "seed \(seed): 유일해인데 측정 불가")
        }
    }

    /// 난이도 측정은 모든 입력에서 항상 종료된다(무한 루프/크래시 없음).
    @Test
    func ratingTerminates() {
        let generator = HashiGenerator(size: 7)
        for seed in UInt64(20)...28 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .hard, using: &rng)
            _ = rater.rate(board)
        }
    }

    /// 측정된 난이도는 항상 정의된 세 단계 중 하나로 매핑된다.
    @Test
    func rateMapsToKnownDifficulty() {
        let generator = HashiGenerator(size: 7)
        var rng = SeededGenerator(seed: 5)
        let board = generator.generate(difficulty: .medium, using: &rng)
        if let rating = rater.rate(board) {
            #expect([.easy, .medium, .hard].contains(rating))
        }
    }
}
