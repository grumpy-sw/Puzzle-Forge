/// SlitherlinkBoard ↔ PuzzleDefinition 변환.
///
/// 정의에는 단서(크기·숫자)만 담는다 — 그려진 변은 플레이어 진행이지 퍼즐의 일부가 아니다.
extension PuzzleDefinition {
    public static func make(from board: SlitherlinkBoard, id: String? = nil, difficulty: String? = nil) -> PuzzleDefinition {
        let clues = board.clues.map {
            Slitherlink.Clue(row: $0.position.row, col: $0.position.col, count: $0.count)
        }
        return PuzzleDefinition(
            id: id, kind: .slitherlink, difficulty: difficulty,
            payload: .slitherlink(Slitherlink(size: board.size, clues: clues))
        )
    }

    public func slitherlinkBoard() -> SlitherlinkBoard? {
        guard case let .slitherlink(p) = payload else { return nil }
        let clues = p.clues.map {
            SlitherlinkBoard.Clue(position: GridPosition(row: $0.row, col: $0.col), count: $0.count)
        }
        return SlitherlinkBoard(size: p.size, clues: clues)
    }
}
