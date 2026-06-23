/// TakuzuBoard ↔ PuzzleDefinition 변환.
extension PuzzleDefinition {
    public static func make(from board: TakuzuBoard, id: String? = nil, difficulty: String? = nil) -> PuzzleDefinition {
        var givens = [String]()
        for r in 0..<board.size {
            var line = ""
            for c in 0..<board.size {
                let pos = GridPosition(row: r, col: c)
                if board.isGiven(pos) {
                    line += board[pos] == .zero ? "0" : "1"
                } else {
                    line += "."
                }
            }
            givens.append(line)
        }
        let constraints = board.constraints.map {
            Takuzu.Constraint(
                ar: $0.a.row, ac: $0.a.col, br: $0.b.row, bc: $0.b.col,
                kind: $0.kind == .equal ? "equal" : "different"
            )
        }
        return PuzzleDefinition(
            id: id, kind: .takuzu, difficulty: difficulty,
            payload: .takuzu(Takuzu(size: board.size, givens: givens, constraints: constraints))
        )
    }

    /// kind가 takuzu가 아니면 nil.
    public func takuzuBoard() -> TakuzuBoard? {
        guard case let .takuzu(p) = payload else { return nil }
        let constraints = p.constraints.map { dto in
            TakuzuBoard.Constraint(
                a: GridPosition(row: dto.ar, col: dto.ac),
                b: GridPosition(row: dto.br, col: dto.bc),
                kind: dto.kind == "equal" ? .equal : .different
            )
        }
        return TakuzuBoard(lines: p.givens, constraints: constraints)
    }
}
