import Foundation

/// 한 판의 플레이 상태. 보드 + Undo/Redo 히스토리 + 완료 시각.
///
/// Undo는 스냅샷 복원이라 O(1)이다. Move 역연산이 없으므로
/// 새 퍼즐 타입을 추가해도 Undo 로직을 다시 작성할 일이 없다.
public struct PuzzleSession<Board: PuzzleBoard>: Equatable, Sendable {
    public private(set) var current: Board
    public private(set) var undoStack: [Board] = []
    public private(set) var redoStack: [Board] = []
    public var completedAt: Date?

    public init(board: Board) {
        self.current = board
    }

    public var canUndo: Bool { !undoStack.isEmpty }
    public var canRedo: Bool { !redoStack.isEmpty }
    public var isCompleted: Bool { completedAt != nil }

    /// 새 보드 상태를 기록한다. 변화가 없으면 히스토리를 쌓지 않는다.
    /// - Returns: 보드가 실제로 바뀌었는지 여부. UI 피드백 분기에 쓴다.
    @discardableResult
    public mutating func push(_ newBoard: Board) -> Bool {
        guard newBoard != current else { return false }
        undoStack.append(current)
        redoStack.removeAll()
        current = newBoard
        return true
    }

    public mutating func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(current)
        current = previous
    }

    public mutating func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(current)
        current = next
    }

    /// 퍼즐을 시작한 최초 보드. Undo 히스토리의 바닥이 곧 시작 상태다.
    public var initialBoard: Board {
        undoStack.first ?? current
    }

    /// 처음 상태로 되돌린다. 히스토리도 비우므로 되돌릴 수 없다 —
    /// 호출 전에 반드시 사용자 확인을 거칠 것.
    public mutating func reset() {
        self = PuzzleSession(board: initialBoard)
    }
}

/// Undo/Redo 스택까지 통째로 저장한다 — 복원 후에도 실행 취소가 그대로 동작한다.
extension PuzzleSession: Codable {}
