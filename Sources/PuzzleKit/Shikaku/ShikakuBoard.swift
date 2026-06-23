/// 시카쿠 보드.
public struct ShikakuBoard: PuzzleBoard {
    /// 칸에 적힌 숫자. 이 숫자를 넓이로 갖는 직사각형이 정확히 하나 덮어야 한다.
    public struct Clue: Equatable, Codable, Sendable {
        public let position: GridPosition
        public let area: Int

        public init(position: GridPosition, area: Int) {
            self.position = position
            self.area = area
        }
    }

    public struct Rect: Equatable, Codable, Sendable {
        public let row: Int
        public let col: Int
        public let width: Int
        public let height: Int

        /// 임의의 두 모서리로부터 정규화된 직사각형을 만든다.
        public init(from a: GridPosition, to b: GridPosition) {
            self.row = min(a.row, b.row)
            self.col = min(a.col, b.col)
            self.width = abs(a.col - b.col) + 1
            self.height = abs(a.row - b.row) + 1
        }

        public var area: Int { width * height }

        public func contains(_ position: GridPosition) -> Bool {
            (row..<row + height).contains(position.row)
                && (col..<col + width).contains(position.col)
        }

        public func overlaps(_ other: Rect) -> Bool {
            row < other.row + other.height && other.row < row + height
                && col < other.col + other.width && other.col < col + width
        }

        public var positions: [GridPosition] {
            (row..<row + height).flatMap { r in
                (col..<col + width).map { c in GridPosition(row: r, col: c) }
            }
        }
    }

    public enum Move: Equatable, Sendable {
        /// 드래그의 시작/끝 칸. 순서와 방향은 무관하다.
        case draw(from: GridPosition, to: GridPosition)
        /// 이 칸을 덮고 있는 직사각형을 제거.
        case remove(at: GridPosition)
    }

    public let size: Int
    public let clues: [Clue]
    public var rects: [Rect] = []

    public init(size: Int, clues: [Clue], rects: [Rect] = []) {
        self.size = size
        self.clues = clues
        self.rects = rects
    }

    public func clue(at position: GridPosition) -> Clue? {
        clues.first { $0.position == position }
    }

    public func rect(at position: GridPosition) -> Rect? {
        rects.first { $0.contains(position) }
    }
}
