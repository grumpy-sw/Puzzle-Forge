/// NurikabeBoard ↔ PuzzleDefinition 변환.
///
/// payload엔 단서(시드 칸 + 숫자)만 싣는다 — 보드는 빈 상태로 복원한다 (Shikaku와 동일).
extension PuzzleDefinition {
    public static func make(from board: NurikabeBoard, id: String? = nil, difficulty: String? = nil) -> PuzzleDefinition {
        let clues = board.clues.map {
            Nurikabe.Clue(row: $0.position.row, col: $0.position.col, count: $0.count)
        }
        return PuzzleDefinition(
            id: id, kind: .nurikabe, difficulty: difficulty,
            payload: .nurikabe(Nurikabe(size: board.size, clues: clues))
        )
    }

    public func nurikabeBoard() -> NurikabeBoard? {
        guard case let .nurikabe(p) = payload else { return nil }
        let clues = p.clues.map {
            NurikabeBoard.Clue(position: GridPosition(row: $0.row, col: $0.col), count: $0.count)
        }
        return NurikabeBoard(size: p.size, clues: clues)
    }
}
