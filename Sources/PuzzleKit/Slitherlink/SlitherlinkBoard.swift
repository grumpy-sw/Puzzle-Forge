/// 슬리더링크 보드.
///
/// 칸(`size`×`size`) 사이의 점 격자((size+1)×(size+1)) 위에서, 점과 점을 잇는 변(edge)을
/// 골라 **하나의 닫힌 고리**를 만든다. 각 숫자 칸은 그 칸을 둘러싼 네 변 중 몇 개가
/// 선이어야 하는지를 가리킨다.
///
/// 변은 세 상태를 순환한다: 빈 변 → 선 → X(선 아님 표시) → 빈 변.
/// X는 순수한 플레이어 메모다 — 규칙·완료 판정은 오직 `line` 변만 본다.
///
/// 보드는 값 타입 스냅샷이라 Undo가 통째 복사다. 변은 가로 (size+1)×size,
/// 세로 size×(size+1)로, 9×9라도 180개 수준이라 가볍다.
public struct SlitherlinkBoard: PuzzleBoard {

    // MARK: - Nested Types

    /// 한 변의 상태. 탭 1회의 순환: 빈 변 → 선 → X → 빈 변.
    public enum EdgeState: Int, Equatable, Codable, Sendable {
        case empty
        case line
        case cross

        public var next: EdgeState {
            switch self {
            case .empty: .line
            case .line: .cross
            case .cross: .empty
            }
        }
    }

    public enum Orientation: Int, Equatable, Codable, Sendable {
        /// 점(r,c)–(r,c+1)을 잇는 가로 변. r ∈ 0...size, c ∈ 0..<size.
        case horizontal
        /// 점(r,c)–(r+1,c)을 잇는 세로 변. r ∈ 0..<size, c ∈ 0...size.
        case vertical
    }

    /// 변의 식별자 (방향 + 좌상단 점 인덱스).
    public struct Edge: Equatable, Hashable, Sendable {
        public let orientation: Orientation
        public let row: Int
        public let col: Int

        public init(orientation: Orientation, row: Int, col: Int) {
            self.orientation = orientation
            self.row = row
            self.col = col
        }

        public static func horizontal(row: Int, col: Int) -> Edge {
            Edge(orientation: .horizontal, row: row, col: col)
        }
        public static func vertical(row: Int, col: Int) -> Edge {
            Edge(orientation: .vertical, row: row, col: col)
        }
    }

    /// 칸의 숫자 단서. `count`(0–3)만큼 그 칸의 네 변이 선이어야 한다.
    public struct Clue: Equatable, Codable, Sendable {
        public let position: GridPosition
        public let count: Int

        public init(position: GridPosition, count: Int) {
            self.position = position
            self.count = count
        }
    }

    public enum Move: Equatable, Sendable {
        /// 이 변의 상태를 한 단계 순환시킨다.
        case toggleEdge(Edge)
    }

    // MARK: - State

    public let size: Int
    public let clues: [Clue]
    /// 가로 변: (size+1)행 × size열.
    public var horizontal: [[EdgeState]]
    /// 세로 변: size행 × (size+1)열.
    public var vertical: [[EdgeState]]

    /// 칸 → 단서 인덱스(없으면 -1). clues에서 파생되며 직렬화하지 않는다.
    private let clueIndex: [[Int]]

    public init(
        size: Int,
        clues: [Clue],
        horizontal: [[EdgeState]]? = nil,
        vertical: [[EdgeState]]? = nil
    ) {
        self.size = size
        self.clues = clues
        self.horizontal = horizontal
            ?? [[EdgeState]](repeating: [EdgeState](repeating: .empty, count: size), count: size + 1)
        self.vertical = vertical
            ?? [[EdgeState]](repeating: [EdgeState](repeating: .empty, count: size + 1), count: size)

        var index = [[Int]](repeating: [Int](repeating: -1, count: size), count: size)
        for (i, clue) in clues.enumerated() {
            index[clue.position.row][clue.position.col] = i
        }
        self.clueIndex = index
    }

    // MARK: - Queries

    public func isValid(_ edge: Edge) -> Bool {
        switch edge.orientation {
        case .horizontal:
            return (0...size).contains(edge.row) && (0..<size).contains(edge.col)
        case .vertical:
            return (0..<size).contains(edge.row) && (0...size).contains(edge.col)
        }
    }

    public func state(of edge: Edge) -> EdgeState {
        switch edge.orientation {
        case .horizontal: return horizontal[edge.row][edge.col]
        case .vertical: return vertical[edge.row][edge.col]
        }
    }

    public mutating func setState(_ state: EdgeState, of edge: Edge) {
        switch edge.orientation {
        case .horizontal: horizontal[edge.row][edge.col] = state
        case .vertical: vertical[edge.row][edge.col] = state
        }
    }

    public func clue(at position: GridPosition) -> Clue? {
        let i = clueIndex[position.row][position.col]
        return i >= 0 ? clues[i] : nil
    }

    public func isClue(_ position: GridPosition) -> Bool {
        clueIndex[position.row][position.col] >= 0
    }

    /// 칸(r,c)을 둘러싼 네 변.
    public func edges(around cell: GridPosition) -> [Edge] {
        let r = cell.row, c = cell.col
        return [
            .horizontal(row: r, col: c),       // 위
            .horizontal(row: r + 1, col: c),   // 아래
            .vertical(row: r, col: c),         // 왼쪽
            .vertical(row: r, col: c + 1),     // 오른쪽
        ]
    }

    /// 칸을 둘러싼 변 중 `line` 상태인 변의 수.
    public func lineCount(around cell: GridPosition) -> Int {
        edges(around: cell).reduce(0) { $0 + (state(of: $1) == .line ? 1 : 0) }
    }
}

// MARK: - Codable

/// clueIndex는 clues에서 파생되므로 직렬화하지 않는다.
extension SlitherlinkBoard: Codable {
    enum CodingKeys: String, CodingKey {
        case size, clues, horizontal, vertical
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let size = try container.decode(Int.self, forKey: .size)
        let clues = try container.decode([Clue].self, forKey: .clues)
        let horizontal = try container.decodeIfPresent([[EdgeState]].self, forKey: .horizontal)
        let vertical = try container.decodeIfPresent([[EdgeState]].self, forKey: .vertical)
        self.init(size: size, clues: clues, horizontal: horizontal, vertical: vertical)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(size, forKey: .size)
        try container.encode(clues, forKey: .clues)
        try container.encode(horizontal, forKey: .horizontal)
        try container.encode(vertical, forKey: .vertical)
    }
}

// MARK: - Equatable

/// clueIndex는 파생값이라 비교에서 제외한다.
extension SlitherlinkBoard {
    public static func == (lhs: SlitherlinkBoard, rhs: SlitherlinkBoard) -> Bool {
        lhs.size == rhs.size
            && lhs.clues == rhs.clues
            && lhs.horizontal == rhs.horizontal
            && lhs.vertical == rhs.vertical
    }
}
