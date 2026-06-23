/// 퍼즐 규칙의 단일 진입점. UI 없이 동작하며, 상태를 갖지 않는다.
public protocol PuzzleEngine: Sendable {
    associatedtype Board: PuzzleBoard

    /// 엔진은 상태가 없으므로 인자 없이 생성 가능해야 한다.
    /// (PuzzleShellFeature가 제네릭으로 엔진을 직접 만들 수 있게 한다)
    init()

    /// Move를 적용한 새 보드를 돌려준다.
    /// 규칙상 불가능한 Move는 보드를 그대로 돌려준다 — 에러를 던지지 않는다.
    /// (실수를 벌하지 않는다. UI는 변화 없음을 감지해 가벼운 피드백만 준다.)
    func apply(_ move: Board.Move, to board: Board) -> Board

    /// 완료 판정. 모든 제약이 충족된 상태인지 검사한다.
    func isComplete(_ board: Board) -> Bool

    /// 완성 후 완료 오버레이를 띄우기까지의 지연.
    /// 종류별 완성 축하 연출이 길면(예: 슬리더링크 고리 스윕) 그만큼 늘린다.
    /// 기본은 짧은 지연(마지막 수가 보드에 반영되는 걸 먼저 보여줄 정도)이다.
    func completionPopupDelay(_ board: Board) -> Duration
}

extension PuzzleEngine {
    public func completionPopupDelay(_ board: Board) -> Duration { .milliseconds(400) }
}
