/// ShikakuBoard ↔ PuzzleDefinition 변환.
extension PuzzleDefinition {
    public static func make(from board: ShikakuBoard, id: String? = nil, difficulty: String? = nil) -> PuzzleDefinition {
        let clues = board.clues.map {
            Shikaku.Clue(row: $0.position.row, col: $0.position.col, area: $0.area)
        }
        return PuzzleDefinition(
            id: id, kind: .shikaku, difficulty: difficulty,
            payload: .shikaku(Shikaku(size: board.size, clues: clues))
        )
    }

    public func shikakuBoard() -> ShikakuBoard? {
        guard case let .shikaku(p) = payload else { return nil }
        let clues = p.clues.map {
            ShikakuBoard.Clue(position: GridPosition(row: $0.row, col: $0.col), area: $0.area)
        }
        return ShikakuBoard(size: p.size, clues: clues)
    }
}
