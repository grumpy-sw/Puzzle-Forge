import Testing
import PuzzleKit

struct NurikabeEngineTests {
    let engine = NurikabeEngine()

    // MARK: - apply

    @Test
    func toggleCyclesEmptySeaIslandEmpty() {
        var board = NurikabeBoard(size: 3, clues: [.init(position: .init(row: 0, col: 0), count: 1)])
        let pos = GridPosition(row: 1, col: 1)
        #expect(board[pos] == .empty)
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .sea)
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .island)
        board = engine.apply(.toggle(pos), to: board)
        #expect(board[pos] == .empty)
    }

    @Test
    func clueCellIsFixedIsland() {
        let board = NurikabeBoard(size: 3, clues: [.init(position: .init(row: 0, col: 0), count: 1)])
        let cluePos = GridPosition(row: 0, col: 0)
        #expect(board[cluePos] == .island)
        // 단서 칸 토글은 무시 — 보드 불변
        let after = engine.apply(.toggle(cluePos), to: board)
        #expect(after == board)
    }

    // MARK: - isComplete

    /// 모든 단서가 1칸 섬인 5×5 — 나머지 전부 바다가 유일 해.
    private func solvedSampleSolution() -> NurikabeBoard {
        var board = NurikabePuzzles.sample
        for r in 0..<5 {
            for c in 0..<5 {
                let pos = GridPosition(row: r, col: c)
                if !board.isClue(pos) { board[pos] = .sea }
            }
        }
        return board
    }

    @Test
    func completeWhenAllRulesSatisfied() {
        #expect(engine.isComplete(solvedSampleSolution()))
    }

    @Test
    func incompleteWhenEmptyCellRemains() {
        var board = solvedSampleSolution()
        board[GridPosition(row: 1, col: 1)] = .empty
        #expect(!engine.isComplete(board))
    }

    @Test
    func incompleteWhenIslandTooLarge() {
        // 단서 1짜리 섬을 2칸으로 키우면 크기 불일치 → 미완성
        var board = solvedSampleSolution()
        board[GridPosition(row: 1, col: 0)] = .island  // (0,0) 단서 섬에 붙음
        #expect(!engine.isComplete(board))
    }

    @Test
    func incompleteWhenTwoByTwoSeaExists() {
        // 2×2 바다가 생기도록 단서를 성기게 둔 4×4
        var board = NurikabeBoard(size: 4, clues: [.init(position: .init(row: 0, col: 0), count: 1)])
        for r in 0..<4 {
            for c in 0..<4 {
                let pos = GridPosition(row: r, col: c)
                if !board.isClue(pos) { board[pos] = .sea }
            }
        }
        // 단서 1짜리 섬 + 나머지 전부 바다 → 2×2 바다 다수 → 미완성
        #expect(!engine.isComplete(board))
    }

    // MARK: - conflictPositions

    @Test
    func conflictHighlightsTwoByTwoSea() {
        var board = NurikabeBoard(size: 4, clues: [.init(position: .init(row: 0, col: 0), count: 1)])
        // (2,2),(2,3),(3,2),(3,3) 바다 블록
        for p in [GridPosition(row: 2, col: 2), .init(row: 2, col: 3), .init(row: 3, col: 2), .init(row: 3, col: 3)] {
            board[p] = .sea
        }
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts.contains(GridPosition(row: 2, col: 2)))
        #expect(conflicts.contains(GridPosition(row: 3, col: 3)))
    }

    @Test
    func conflictHighlightsOversizedIsland() {
        var board = NurikabeBoard(size: 4, clues: [.init(position: .init(row: 0, col: 0), count: 1)])
        // 단서 1짜리 섬을 (0,1)까지 확장 → 크기 2 > 1 확정 위반
        board[GridPosition(row: 0, col: 1)] = .island
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts.contains(GridPosition(row: 0, col: 0)))
        #expect(conflicts.contains(GridPosition(row: 0, col: 1)))
    }

    @Test
    func undersizedIslandIsNotFlagged() {
        // 큰 단서의 섬이 아직 부족한 건 진행 중 — 표시 안 함
        let board = NurikabeBoard(size: 4, clues: [.init(position: .init(row: 0, col: 0), count: 3)])
        // 섬이 단서 칸(크기1)만 — 3보다 작음
        let conflicts = engine.conflictPositions(in: board)
        #expect(conflicts.isEmpty)
    }
}
