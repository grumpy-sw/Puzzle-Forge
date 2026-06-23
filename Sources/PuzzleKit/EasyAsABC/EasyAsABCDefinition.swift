/// EasyAsABCBoard ↔ PuzzleDefinition 변환.
///
/// payload엔 보드 크기·글자 수·가장자리 단서만 싣는다 — 내부 given이 없으므로
/// 보드는 빈 상태로 복원한다(정답은 저장하지 않는다 — 규칙 검사로 완료 판정).
extension PuzzleDefinition {
    public static func make(from board: EasyAsABCBoard, id: String? = nil, difficulty: String? = nil) -> PuzzleDefinition {
        PuzzleDefinition(
            id: id, kind: .easyAsABC, difficulty: difficulty,
            payload: .easyAsABC(EasyAsABC(
                size: board.size,
                letters: board.letters,
                top: board.top,
                bottom: board.bottom,
                left: board.left,
                right: board.right
            ))
        )
    }

    public func easyAsABCBoard() -> EasyAsABCBoard? {
        guard case let .easyAsABC(p) = payload else { return nil }
        return EasyAsABCBoard(
            size: p.size,
            letters: p.letters,
            top: p.top,
            bottom: p.bottom,
            left: p.left,
            right: p.right
        )
    }
}
