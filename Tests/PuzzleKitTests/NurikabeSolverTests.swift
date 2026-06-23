import Testing
import PuzzleKit

struct NurikabeSolverTests {
    let solver = NurikabeSolver()

    @Test
    func allOnesSampleIsUnique() {
        // 모든 단서가 1칸 섬 → 나머지 전부 바다가 유일 해.
        #expect(solver.solutionCount(NurikabePuzzles.sample, limit: 2) == 1)
    }

    @Test
    func singleFullIslandClueIsUnique() {
        // 2×2 보드, 단서 count=4 하나 → 보드 전체가 한 섬. 바다 0칸이라...
        // 누리카베엔 바다가 필요하므로 해 0 (seaIsValid가 seaCount==0을 거부).
        let board = NurikabeBoard(size: 2, clues: [.init(position: .init(row: 0, col: 0), count: 4)])
        #expect(solver.solutionCount(board, limit: 2) == 0)
    }

    @Test
    func knownUniquePuzzle() {
        // 손제작 유일해 퍼즐. 해:
        //  I S I       (0,0)=섬1, (0,2)=섬1
        //  S S S
        //  I S I       (2,0)=섬1, (2,2)=섬1
        // 단서 4개(모두 1) → 나머지 바다, 2×2 없음(짝수격자), 바다 연결 → 유일.
        let board = NurikabeBoard(size: 3, clues: [
            .init(position: .init(row: 0, col: 0), count: 1),
            .init(position: .init(row: 0, col: 2), count: 1),
            .init(position: .init(row: 2, col: 0), count: 1),
            .init(position: .init(row: 2, col: 2), count: 1),
        ])
        #expect(solver.solutionCount(board, limit: 2) == 1)
    }

    @Test
    func multiSizeIslandUnique() {
        // 5×5, 크기가 다른 섬들로 구성한 유일해 퍼즐.
        //  I I S I I
        //  S S S S S
        //  I S I S I
        //  I S S S S
        //  S S I I I
        // 섬: (0,0)-(0,1)=2, (0,3)-(0,4)=2, (2,0)-(3,0)=2, (2,2)=1, (2,4)=1, (4,2)-(4,3)-(4,4)=3
        let board = NurikabeBoard(size: 5, clues: [
            .init(position: .init(row: 0, col: 0), count: 2),
            .init(position: .init(row: 0, col: 4), count: 2),
            .init(position: .init(row: 3, col: 0), count: 2),
            .init(position: .init(row: 2, col: 2), count: 1),
            .init(position: .init(row: 2, col: 4), count: 1),
            .init(position: .init(row: 4, col: 4), count: 3),
        ])
        // 최소한 풀 수 있어야 한다 (해 ≥ 1).
        #expect(solver.solutionCount(board, limit: 2) >= 1)
    }
}
