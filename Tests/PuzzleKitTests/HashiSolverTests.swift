import Testing
import PuzzleKit

struct HashiSolverTests {
    let solver = HashiSolver()

    @Test
    func sampleHasSolution() {
        // 손제작 sample이 풀리는지 (유일성은 별도 확인)
        #expect(solver.solutionCount(HashiPuzzles.sample, limit: 2) >= 1)
    }

    @Test
    func twoIslandsSingleBridgeIsUnique() {
        // 1—1 두 섬: 다리 1개로 유일하게 연결
        let board = HashiBoard(
            size: 1,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 1),
                .init(position: .init(row: 0, col: 2), required: 1),
            ]
        )
        // size 1은 비현실적이므로 좌표만 활용 (격자 크기는 검증에 영향 없음)
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }

    @Test
    func twoIslandsDoubleBridgeIsUnique() {
        // 2—2 두 섬: 다리 2개로 유일
        let board = HashiBoard(
            size: 3,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 2),
                .init(position: .init(row: 0, col: 2), required: 2),
            ]
        )
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }

    @Test
    func disconnectableLayoutIsNotCounted() {
        // 네 섬이 두 쌍(1—1, 1—1)으로만 연결 가능 → 전체가 연결되지 않으므로 해 0
        let board = HashiBoard(
            size: 3,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 1),
                .init(position: .init(row: 0, col: 2), required: 1),
                .init(position: .init(row: 2, col: 0), required: 1),
                .init(position: .init(row: 2, col: 2), required: 1),
            ]
        )
        // 각 섬 차수 1 → 가로 두 쌍 또는 세로 두 쌍. 어느 쪽도 전체 연결 불가 → 0
        #expect(solver.solutionCount(board, limit: 2) == 0)
    }

    @Test
    func unsatisfiableDegreeHasZeroSolutions() {
        // 외딴 섬: 닿을 수 있는 다른 섬이 없는데 차수 1 요구 → 불가
        let board = HashiBoard(
            size: 3,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 1),
                .init(position: .init(row: 0, col: 2), required: 1),
                .init(position: .init(row: 2, col: 1), required: 1),
            ]
        )
        // (2,1)은 어느 섬과도 같은 행/열이 아니다 → 연결 불가 → 0
        #expect(solver.solutionCount(board, limit: 2) == 0)
    }
}
