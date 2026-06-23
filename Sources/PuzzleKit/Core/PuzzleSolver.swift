/// 퍼즐의 해를 세는 검증기. 생성된·손제작 퍼즐이 "유일해"인지 판정하는 게 주 용도다.
///
/// 해 개수를 끝까지 세지 않고 `limit`에서 멈춘다 — 유일해 판정은 2개째를
/// 발견하는 순간 "복수해"로 결론 나므로 `limit: 2`면 충분하다.
public protocol PuzzleSolver {
    associatedtype Board: PuzzleBoard
    init()

    /// 주어진 보드(부분적으로 채워졌을 수 있음)에서 규칙을 만족하는 완성 해의 개수.
    /// 단, `limit`개를 찾으면 즉시 중단하고 그 값을 돌려준다.
    func solutionCount(_ board: Board, limit: Int) -> Int
}

extension PuzzleSolver {
    /// 정확히 하나의 해를 갖는가 (좋은 퍼즐의 필요조건).
    public func hasUniqueSolution(_ board: Board) -> Bool {
        solutionCount(board, limit: 2) == 1
    }
}
