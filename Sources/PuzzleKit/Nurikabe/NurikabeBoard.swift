/// 누리카베 보드.
///
/// 숫자(단서) 칸은 각 섬의 고정 시드다 — 숫자만큼의 칸을 가진 섬이 되어야 한다.
/// 플레이어는 나머지 칸을 바다(sea) 또는 섬(island)으로 칠한다. 단서 칸은 항상
/// 섬으로 간주하며 토글할 수 없다(`marks`에 `.island`로 고정 저장한다 — 단일 진실원천).
///
/// 보드는 값 타입 스냅샷이라 Undo가 통째 복사다. 최대 12×12=144칸으로 가볍다.
public struct NurikabeBoard: PuzzleBoard {
    /// 칸의 상태.
    public enum Mark: Int, Equatable, Codable, Sendable {
        case empty
        case sea
        case island

        /// 탭 1회의 순환: 빈 칸 → 바다 → 섬 → 빈 칸.
        public var next: Mark {
            switch self {
            case .empty: .sea
            case .sea: .island
            case .island: .empty
            }
        }
    }

    /// 섬의 시드. `count`만큼의 칸을 가진 섬이 이 칸을 포함해야 한다.
    public struct Clue: Equatable, Codable, Sendable {
        public let position: GridPosition
        public let count: Int

        public init(position: GridPosition, count: Int) {
            self.position = position
            self.count = count
        }
    }

    public enum Move: Equatable, Sendable {
        /// 이 칸의 마크를 한 단계 순환시킨다. 단서 칸이면 무시된다.
        case toggle(GridPosition)
    }

    public let size: Int
    public let clues: [Clue]
    public var marks: [[Mark]]

    /// 단서 위치 빠른 조회용 인덱스. (Codable 제외 — clues에서 복원)
    private let clueIndex: [[Int]]

    public init(size: Int, clues: [Clue], marks: [[Mark]]? = nil) {
        self.size = size
        self.clues = clues

        var index = [[Int]](repeating: [Int](repeating: -1, count: size), count: size)
        for (i, clue) in clues.enumerated() {
            index[clue.position.row][clue.position.col] = i
        }
        self.clueIndex = index

        // 마크 초기화: 단서 칸은 항상 섬으로 고정한다.
        var grid = marks ?? [[Mark]](repeating: [Mark](repeating: .empty, count: size), count: size)
        for clue in clues {
            grid[clue.position.row][clue.position.col] = .island
        }
        self.marks = grid
    }

    public subscript(_ position: GridPosition) -> Mark {
        get { marks[position.row][position.col] }
        set { marks[position.row][position.col] = newValue }
    }

    public func mark(at position: GridPosition) -> Mark {
        marks[position.row][position.col]
    }

    public func isClue(_ position: GridPosition) -> Bool {
        clueIndex[position.row][position.col] >= 0
    }

    public func clue(at position: GridPosition) -> Clue? {
        let i = clueIndex[position.row][position.col]
        return i >= 0 ? clues[i] : nil
    }

    /// 보드 안의 좌표인가.
    public func contains(_ position: GridPosition) -> Bool {
        (0..<size).contains(position.row) && (0..<size).contains(position.col)
    }
}

// MARK: - Codable

/// clueIndex는 clues에서 파생되므로 직렬화하지 않는다 — size/clues/marks만 인코딩하고
/// 디코딩 시 designated init으로 인덱스를 재구성한다.
extension NurikabeBoard: Codable {
    enum CodingKeys: String, CodingKey {
        case size, clues, marks
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let size = try container.decode(Int.self, forKey: .size)
        let clues = try container.decode([Clue].self, forKey: .clues)
        let marks = try container.decode([[Mark]].self, forKey: .marks)
        self.init(size: size, clues: clues, marks: marks)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(size, forKey: .size)
        try container.encode(clues, forKey: .clues)
        try container.encode(marks, forKey: .marks)
    }
}

// MARK: - Equatable

/// clueIndex는 파생값이므로 비교에서 제외한다 (size/clues/marks만으로 동등).
extension NurikabeBoard {
    public static func == (lhs: NurikabeBoard, rhs: NurikabeBoard) -> Bool {
        lhs.size == rhs.size && lhs.clues == rhs.clues && lhs.marks == rhs.marks
    }
}
