/// 하시(橋をかけろ) 보드.
///
/// 격자 위의 섬(Island)들을 다리(Bridge)로 연결한다.
/// 각 섬의 숫자 = 연결된 다리 수의 합.
/// 다리는 가로·세로만 가능하며 교차 불가, 섬 사이에 다른 섬이 없어야 한다.
public struct HashiBoard: PuzzleBoard {

    // MARK: - Nested Types

    public struct Island: Equatable, Codable, Sendable {
        public let position: GridPosition
        /// 이 섬에 연결되어야 하는 다리 수 합계 (1–8).
        public let required: Int

        public init(position: GridPosition, required: Int) {
            self.position = position
            self.required = required
        }
    }

    public struct Bridge: Equatable, Codable, Sendable {
        /// 다리의 양 끝 섬. a 가 항상 "더 작은" 쪽 (row·col 기준).
        public let a: GridPosition
        public let b: GridPosition
        /// 1 또는 2.
        public var count: Int

        public init(a: GridPosition, b: GridPosition, count: Int) {
            self.a = a
            self.b = b
            self.count = count
        }

        public var isHorizontal: Bool { a.row == b.row }

        /// 두 끝 사이의 내부 격자 위치들 (끝점 제외).
        public var innerPositions: [GridPosition] {
            if isHorizontal {
                return (min(a.col, b.col) + 1 ..< max(a.col, b.col)).map {
                    GridPosition(row: a.row, col: $0)
                }
            } else {
                return (min(a.row, b.row) + 1 ..< max(a.row, b.row)).map {
                    GridPosition(row: $0, col: a.col)
                }
            }
        }
    }

    public enum Move: Equatable, Sendable {
        /// 두 섬 사이의 다리를 0→1→2→0 순환.
        case toggleBridge(a: GridPosition, b: GridPosition)
    }

    // MARK: - State

    public let size: Int
    public let islands: [Island]
    public var bridges: [Bridge] = []

    public init(size: Int, islands: [Island], bridges: [Bridge] = []) {
        self.size = size
        self.islands = islands
        self.bridges = bridges
    }

    // MARK: - Queries

    public func island(at position: GridPosition) -> Island? {
        islands.first { $0.position == position }
    }

    public func bridge(between a: GridPosition, and b: GridPosition) -> Bridge? {
        bridges.first { ($0.a == a && $0.b == b) || ($0.a == b && $0.b == a) }
    }

    /// 섬에 연결된 다리 수 합계.
    public func bridgeCount(at position: GridPosition) -> Int {
        bridges
            .filter { $0.a == position || $0.b == position }
            .reduce(0) { $0 + $1.count }
    }
}
