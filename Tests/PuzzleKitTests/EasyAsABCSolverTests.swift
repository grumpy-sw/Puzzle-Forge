import Testing
import PuzzleKit

struct EasyAsABCSolverTests {
    let solver = EasyAsABCSolver()

    @Test
    func sampleHasUniqueSolution() {
        #expect(solver.hasUniqueSolution(EasyAsABCPuzzles.sample))
    }

    @Test
    func sampleSolutionCountIsOne() {
        #expect(solver.solutionCount(EasyAsABCPuzzles.sample, limit: 2) == 1)
    }

    /// 단서가 전혀 없으면 여러 해가 존재한다(라틴 사각형+빈칸 배치가 다수).
    @Test
    func noCluesHasMultipleSolutions() {
        let board = EasyAsABCBoard(
            size: 4, letters: 3,
            top: [nil, nil, nil, nil],
            bottom: [nil, nil, nil, nil],
            left: [nil, nil, nil, nil],
            right: [nil, nil, nil, nil]
        )
        #expect(solver.solutionCount(board, limit: 2) == 2)  // limit에서 멈춤 → 복수해
    }

    /// 약한 단서는 복수해를 허용한다: 2×2·글자 1종(A)에서 좌/우/상/하 단서가 모두 A라도,
    /// A를 주대각선 또는 반대각선에 놓는 두 배치가 모두 단서를 만족한다 → 복수해.
    @Test
    func weakCluesAllowMultipleSolutions() {
        let board = EasyAsABCBoard(
            size: 2, letters: 1,
            top: [0, 0],
            bottom: [0, 0],
            left: [0, 0],
            right: [0, 0]
        )
        #expect(solver.solutionCount(board, limit: 2) == 2)
    }

    /// 라운드트립: 정의 ↔ 보드 변환 후에도 유일해가 보존된다.
    @Test
    func definitionRoundTripPreservesUniqueness() {
        let definition = PuzzleDefinition.make(from: EasyAsABCPuzzles.sample)
        let restored = definition.easyAsABCBoard()
        #expect(restored != nil)
        #expect(solver.hasUniqueSolution(restored!))
    }
}
