/// Star Battle 보드.
///
/// N×N 격자가 N개의 영역(케이지)으로 분할된다. 각 행·열·영역에 별이 정확히 `stars`개씩
/// 놓이고, 어떤 두 별도 (대각선 포함) 8방향으로 인접하지 않는다. 나머지 칸은 비워 두며,
/// 플레이어는 배제 표시(dot)를 메모로 남길 수 있다(완료 판정엔 영향 없음).
///
/// 영역 분할(`regions`)은 문제의 단서다 — 값은 칸의 영역 id(0‥size−1). 미리 놓인 별은 없다.
/// 보드는 값 타입 스냅샷이라 Undo가 통째 복사다. 최대 10×10=100칸으로 가볍다.
public struct StarBattleBoard: PuzzleBoard {
    /// 칸의 상태.
    public enum Mark: Int, Equatable, Codable, Sendable {
        case empty
        case star
        case dot

        /// 탭 1회의 순환: 빈 칸 → 별 → 배제점 → 빈 칸.
        public var next: Mark {
            switch self {
            case .empty: .star
            case .star: .dot
            case .dot: .empty
            }
        }
    }

    public enum Move: Equatable, Sendable {
        /// 이 칸의 마크를 한 단계 순환시킨다.
        case toggle(GridPosition)
    }

    public let size: Int
    /// 각 행·열·영역에 놓일 별의 수 K.
    public let stars: Int
    /// 칸의 영역 id (0‥size−1). `regions[row][col]`.
    public let regions: [[Int]]
    public var marks: [[Mark]]

    public init(
        size: Int,
        stars: Int,
        regions: [[Int]],
        marks: [[Mark]]? = nil
    ) {
        self.size = size
        self.stars = stars
        self.regions = regions
        self.marks = marks ?? [[Mark]](repeating: [Mark](repeating: .empty, count: size), count: size)
    }

    public subscript(_ position: GridPosition) -> Mark {
        get { marks[position.row][position.col] }
        set { marks[position.row][position.col] = newValue }
    }

    public func mark(at position: GridPosition) -> Mark {
        marks[position.row][position.col]
    }

    public func region(at position: GridPosition) -> Int {
        regions[position.row][position.col]
    }

    /// 보드 안의 좌표인가.
    public func contains(_ position: GridPosition) -> Bool {
        (0..<size).contains(position.row) && (0..<size).contains(position.col)
    }
}

// MARK: - Codable / Equatable (모든 저장 프로퍼티가 값이라 합성으로 충분)

extension StarBattleBoard: Codable {}
