import Testing
import PuzzleKit

struct TakuzuEngineTests {
    let engine = TakuzuEngine()

    /// 유효한 완성 4×4 보드
    /// 0110 / 1001 / 0101 / 1010
    private var solved: TakuzuBoard {
        TakuzuBoard(lines: ["0110", "1001", "0101", "1010"])
    }

    // MARK: - apply

    @Test
    func cycleRotatesEmptyToZeroToOneToEmpty() {
        var board = TakuzuBoard(lines: ["....", "....", "....", "...."])
        let pos = GridPosition(row: 0, col: 0)

        board = engine.apply(.cycle(pos), to: board)
        #expect(board[pos] == .zero)
        board = engine.apply(.cycle(pos), to: board)
        #expect(board[pos] == .one)
        board = engine.apply(.cycle(pos), to: board)
        #expect(board[pos] == .empty)
    }

    @Test
    func givenCellCannotBeChanged() {
        let board = TakuzuBoard(lines: ["0...", "....", "....", "...."])
        let result = engine.apply(.cycle(GridPosition(row: 0, col: 0)), to: board)

        #expect(result == board)
    }

    // MARK: - isComplete

    @Test
    func solvedBoardIsComplete() {
        #expect(engine.isComplete(solved))
    }

    @Test
    func boardWithEmptyCellIsNotComplete() {
        var board = solved
        board[GridPosition(row: 0, col: 0)] = .empty
        #expect(!engine.isComplete(board))
    }

    @Test
    func tripleInRowIsNotComplete() {
        // 0111 — 1이 3연속 + 개수 불균형
        let board = TakuzuBoard(lines: ["0111", "1000", "0101", "1010"])
        #expect(!engine.isComplete(board))
    }

    @Test
    func unbalancedLineIsNotComplete() {
        // 첫 행 0011 → 균형이지만 첫 열 0,0,1,1... 검증용으로 행 불균형 케이스
        let board = TakuzuBoard(lines: ["0001", "1110", "0101", "1010"])
        #expect(!engine.isComplete(board))
    }

    @Test
    func duplicateRowsAreNotComplete() {
        // 행 1·3 동일, 행 2·4 동일 (개수·연속 조건은 만족)
        let board = TakuzuBoard(lines: ["0110", "1001", "0110", "1001"])
        #expect(!engine.isComplete(board))
    }

    @Test
    func sampleSolutionIsComplete() {
        let solution = TakuzuBoard(lines: [
            "010101", "101010", "011010", "100101", "010110", "101001",
        ])
        #expect(engine.isComplete(solution))
    }

    @Test
    func samplePuzzleGivensMatchSolution() {
        let puzzle = TakuzuPuzzles.sample
        let solution = TakuzuBoard(lines: [
            "010101", "101010", "011010", "100101", "010110", "101001",
        ])
        for row in 0..<puzzle.size {
            for col in 0..<puzzle.size {
                let pos = GridPosition(row: row, col: col)
                if puzzle.isGiven(pos) {
                    #expect(puzzle[pos] == solution[pos], "(\(row),\(col)) 불일치")
                }
            }
        }
    }

    // MARK: - 인접 제약

    @Test
    func violatedEqualConstraintIsNotComplete() {
        // solved의 (0,0)=0, (0,1)=1 — equal 제약을 걸면 위반
        let board = TakuzuBoard(
            lines: ["0110", "1001", "0101", "1010"],
            constraints: [.init(
                a: GridPosition(row: 0, col: 0),
                b: GridPosition(row: 0, col: 1),
                kind: .equal
            )]
        )
        #expect(!engine.isComplete(board))
    }

    @Test
    func satisfiedConstraintsAreComplete() {
        let board = TakuzuBoard(
            lines: ["0110", "1001", "0101", "1010"],
            constraints: [
                .init(a: GridPosition(row: 0, col: 1), b: GridPosition(row: 0, col: 2), kind: .equal),
                .init(a: GridPosition(row: 0, col: 0), b: GridPosition(row: 1, col: 0), kind: .different),
            ]
        )
        #expect(engine.isComplete(board))
    }

    @Test
    func violatedConstraintIsConflictWhenBothFilled() {
        let board = TakuzuBoard(
            lines: ["01..", "....", "....", "...."],
            constraints: [.init(
                a: GridPosition(row: 0, col: 0),
                b: GridPosition(row: 0, col: 1),
                kind: .equal
            )]
        )
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts == [GridPosition(row: 0, col: 0), GridPosition(row: 0, col: 1)])
    }

    @Test
    func constraintWithEmptyCellIsNotConflict() {
        let board = TakuzuBoard(
            lines: ["0...", "....", "....", "...."],
            constraints: [.init(
                a: GridPosition(row: 0, col: 0),
                b: GridPosition(row: 0, col: 1),
                kind: .equal
            )]
        )
        #expect(engine.conflictPositions(in: board).isEmpty)
    }

    @Test
    func sampleConstraintsMatchSolution() {
        let solution = TakuzuBoard(
            lines: ["010101", "101010", "011010", "100101", "010110", "101001"],
            constraints: TakuzuPuzzles.sample.constraints
        )
        #expect(engine.isComplete(solution))
    }

    // MARK: - conflictPositions

    @Test
    func noConflictsOnPartialValidBoard() {
        let board = TakuzuBoard(lines: ["01..", "....", "....", "...."])
        #expect(engine.conflictPositions(in: board).isEmpty)
    }

    @Test
    func tripleIsConflict() {
        // 6×6이라 1이 3개여도 개수 초과는 아님 — 순수하게 3연속만 위반
        let board = TakuzuBoard(lines: [
            "111...", "......", "......", "......", "......", "......",
        ])
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts == [
            GridPosition(row: 0, col: 0),
            GridPosition(row: 0, col: 1),
            GridPosition(row: 0, col: 2),
        ])
    }

    @Test
    func overcountedLineIsConflict() {
        // 4×4에서 1이 3개 — 절반(2) 초과, 라인 전체가 위반
        let board = TakuzuBoard(lines: ["11.1", "....", "....", "...."])
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts.count == 4)
        #expect(conflicts.allSatisfy { $0.row == 0 })
    }

    @Test
    func incompleteBalancedLineIsNotConflict() {
        // 0과 1이 절반 이하 — 진행 중일 뿐 위반 아님
        let board = TakuzuBoard(lines: ["01..", "10..", "....", "...."])
        #expect(engine.conflictPositions(in: board).isEmpty)
    }

    @Test
    func duplicateCompleteRowsAreConflict() {
        // 규칙 4: 두 완성된 행이 동일 → 두 행 모두 위반으로 표시 (조용한 미완성 방지)
        let board = TakuzuBoard(lines: ["0101", "1010", "0101", "1010"])
        let conflicts = engine.conflictPositions(in: board)
        // 0행·2행이 같고 1행·3행이 같다 → 16칸 전부 위반
        #expect(conflicts.count == 16)
    }

    @Test
    func duplicateCompleteColumnsAreConflict() {
        // 0열과 1열이 동일(둘 다 0,1,0,1) → 중복 열 경로가 그 칸들을 위반으로 잡는다
        let board = TakuzuBoard(lines: ["0011", "1100", "0011", "1100"])
        let conflicts = engine.conflictPositions(in: board)
        for r in 0..<4 {
            #expect(conflicts.contains(GridPosition(row: r, col: 0)))
            #expect(conflicts.contains(GridPosition(row: r, col: 1)))
        }
    }

    @Test
    func incompleteDuplicateLineIsNotConflict() {
        // 아직 빈 칸이 있는 줄은 비교 대상에서 제외 — 진행 중 과잉 경고 방지
        let board = TakuzuBoard(lines: ["01..", "01..", "....", "...."])
        #expect(engine.conflictPositions(in: board).isEmpty)
    }
}
