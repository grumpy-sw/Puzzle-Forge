/// Easy as ABC (End View) 보드.
///
/// N×N 격자에 A‥(A+K−1) 글자를 채운다. 각 행·열에 K개 글자가 정확히 한 번씩 등장하고
/// 나머지 N−K칸은 빈칸이다(라틴 사각형 + 빈칸). 격자 바깥 가장자리 단서는 그 방향에서
/// **처음 보이는 글자**다 — 일부 변에만 주어진다. 내부에 미리 채워진 글자(given)는 없다.
///
/// 글자는 0‥(letters−1) 인덱스로 다룬다(표시 문자 A/B/C…는 UI에서 매핑). 단서는 변마다
/// 길이 size 배열이고 `nil`은 "그 줄엔 단서 없음"을 뜻한다.
///
/// 보드는 값 타입 스냅샷이라 Undo가 통째 복사다. 최대 7×7=49칸으로 가볍다.
public struct EasyAsABCBoard: PuzzleBoard {
    /// 칸의 상태: 비었거나, 글자 하나(0‥letters−1).
    public enum Cell: Equatable, Codable, Sendable {
        case empty
        case letter(Int)
    }

    public enum Move: Equatable, Sendable {
        /// 이 칸에 글자를 놓는다. `letter`가 `nil`이면 지운다(빈칸).
        /// 범위를 벗어난 글자는 엔진이 무시한다(보드 그대로 반환).
        case place(GridPosition, letter: Int?)
    }

    public let size: Int
    /// 글자 수 K. 사용하는 글자는 0‥(letters−1).
    public let letters: Int
    /// 각 변의 가장자리 단서(길이 size). 값은 글자 인덱스, `nil`은 단서 없음.
    /// top/bottom은 열 기준, left/right는 행 기준이다.
    public let top: [Int?]
    public let bottom: [Int?]
    public let left: [Int?]
    public let right: [Int?]

    public var cells: [[Cell]]

    public init(
        size: Int,
        letters: Int,
        top: [Int?],
        bottom: [Int?],
        left: [Int?],
        right: [Int?],
        cells: [[Cell]]? = nil
    ) {
        self.size = size
        self.letters = letters
        self.top = top
        self.bottom = bottom
        self.left = left
        self.right = right
        self.cells = cells ?? [[Cell]](repeating: [Cell](repeating: .empty, count: size), count: size)
    }

    public subscript(_ position: GridPosition) -> Cell {
        get { cells[position.row][position.col] }
        set { cells[position.row][position.col] = newValue }
    }

    /// 이 칸의 글자 인덱스(빈칸이면 nil).
    public func letter(at position: GridPosition) -> Int? {
        if case let .letter(value) = cells[position.row][position.col] { return value }
        return nil
    }

    /// 보드 안의 좌표인가.
    public func contains(_ position: GridPosition) -> Bool {
        (0..<size).contains(position.row) && (0..<size).contains(position.col)
    }
}

// MARK: - Codable (cells/단서만 — 파생값 없음)

extension EasyAsABCBoard: Codable {}
