/// HitoriBoard ↔ PuzzleDefinition 변환.
///
/// payload엔 보드 크기와 숫자 격자만 싣는다 — 칠하기는 플레이어 입력이므로 보드는 빈
/// (전부 흰) 상태로 복원한다(정답은 저장하지 않는다 — 규칙 검사로 완료 판정).
extension PuzzleDefinition {
    public static func make(from board: HitoriBoard, id: String? = nil, difficulty: String? = nil) -> PuzzleDefinition {
        PuzzleDefinition(
            id: id, kind: .hitori, difficulty: difficulty,
            payload: .hitori(Hitori(
                size: board.size,
                numbers: board.numbers
            ))
        )
    }

    public func hitoriBoard() -> HitoriBoard? {
        guard case let .hitori(p) = payload else { return nil }
        return HitoriBoard(size: p.size, numbers: p.numbers)
    }
}
