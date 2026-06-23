/// 시카쿠 규칙:
/// 1. 모든 칸은 정확히 하나의 직사각형에 덮인다
/// 2. 각 직사각형은 단서를 정확히 1개 포함한다
/// 3. 직사각형의 넓이 = 포함한 단서의 숫자
public struct ShikakuEngine: PuzzleEngine {
    public init() {}

    public func apply(_ move: ShikakuBoard.Move, to board: ShikakuBoard) -> ShikakuBoard {
        switch move {
        case let .draw(from, to):
            let rect = ShikakuBoard.Rect(from: from, to: to)
            guard isInBounds(rect, size: board.size) else { return board }
            guard board.clues.count(where: { rect.contains($0.position) }) == 1 else {
                return board
            }
            var board = board
            if board.rect(at: from) != nil {
                // 기존 직사각형 내부에서 시작: 해당 직사각형을 제거하고 새로 그린다.
                // 다른 겹치는 직사각형도 함께 대체한다.
                board.rects.removeAll { $0.overlaps(rect) }
                board.rects.append(rect)
            } else {
                // 빈 영역에서 시작: 기존 직사각형을 침범하면 불가 (변화 없음 → Shell soft 햅틱)
                guard !board.rects.contains(where: { $0.overlaps(rect) }) else {
                    return board
                }
                board.rects.append(rect)
            }
            return board

        case let .remove(at: position):
            guard let rect = board.rect(at: position) else { return board }
            var board = board
            board.rects.removeAll { $0 == rect }
            return board
        }
    }

    public func isComplete(_ board: ShikakuBoard) -> Bool {
        // 모든 직사각형이 유효하고
        guard board.rects.allSatisfy({ isValidRect($0, in: board) }) else { return false }
        // 모든 칸이 정확히 한 번 덮여야 한다
        // (apply가 겹침을 막으므로 전체 넓이 == 칸 수면 충분하지만, 엔진은 자기완결적으로 검사)
        var covered = Set<GridPosition>()
        for rect in board.rects {
            for position in rect.positions {
                guard covered.insert(position).inserted else { return false }
            }
        }
        return covered.count == board.size * board.size
    }

    /// 확정적으로 잘못된 직사각형들의 칸. 넓이가 단서와 다른 경우만 —
    /// 아직 안 덮인 칸은 위반이 아니라 진행 중이다.
    public func conflictPositions(in board: ShikakuBoard) -> Set<GridPosition> {
        var conflicts = Set<GridPosition>()
        for rect in board.rects where !isValidRect(rect, in: board) {
            conflicts.formUnion(rect.positions)
        }
        return conflicts
    }

    private func isValidRect(_ rect: ShikakuBoard.Rect, in board: ShikakuBoard) -> Bool {
        let contained = board.clues.filter { rect.contains($0.position) }
        return contained.count == 1 && contained[0].area == rect.area
    }

    private func isInBounds(_ rect: ShikakuBoard.Rect, size: Int) -> Bool {
        rect.row >= 0 && rect.col >= 0
            && rect.row + rect.height <= size && rect.col + rect.width <= size
    }
}
