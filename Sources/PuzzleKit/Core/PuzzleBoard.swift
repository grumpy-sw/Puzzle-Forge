/// 모든 퍼즐 보드가 준수하는 계약.
///
/// 보드는 값 타입 스냅샷이다. Undo/Redo는 보드 전체를 복사해 쌓는 방식이므로
/// 보드는 가볍게 유지해야 한다 (그리드 크기 수준의 데이터만).
public protocol PuzzleBoard: Equatable, Codable, Sendable {
    /// 사용자의 단일 입력. 적용은 항상 Engine을 통해서만 한다.
    associatedtype Move: Equatable, Sendable
}
