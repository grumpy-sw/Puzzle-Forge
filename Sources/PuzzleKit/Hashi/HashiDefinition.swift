/// HashiBoard ↔ PuzzleDefinition 변환.
extension PuzzleDefinition {
    public static func make(from board: HashiBoard, id: String? = nil, difficulty: String? = nil) -> PuzzleDefinition {
        let islands = board.islands.map {
            Hashi.Island(row: $0.position.row, col: $0.position.col, required: $0.required)
        }
        return PuzzleDefinition(
            id: id, kind: .hashi, difficulty: difficulty,
            payload: .hashi(Hashi(size: board.size, islands: islands))
        )
    }

    public func hashiBoard() -> HashiBoard? {
        guard case let .hashi(p) = payload else { return nil }
        let islands = p.islands.map {
            HashiBoard.Island(position: GridPosition(row: $0.row, col: $0.col), required: $0.required)
        }
        return HashiBoard(size: p.size, islands: islands)
    }
}
