/// StarBattleBoard ↔ PuzzleDefinition 변환.
///
/// payload엔 보드 크기·별 수·영역 분할만 싣는다 — 미리 놓인 별이 없으므로 보드는 빈 상태로
/// 복원한다(정답은 저장하지 않는다 — 규칙 검사로 완료 판정).
extension PuzzleDefinition {
    public static func make(from board: StarBattleBoard, id: String? = nil, difficulty: String? = nil) -> PuzzleDefinition {
        PuzzleDefinition(
            id: id, kind: .starBattle, difficulty: difficulty,
            payload: .starBattle(StarBattle(
                size: board.size,
                stars: board.stars,
                regions: board.regions
            ))
        )
    }

    public func starBattleBoard() -> StarBattleBoard? {
        guard case let .starBattle(p) = payload else { return nil }
        return StarBattleBoard(size: p.size, stars: p.stars, regions: p.regions)
    }
}
