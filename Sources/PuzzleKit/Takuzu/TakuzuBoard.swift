/// 타쿠즈(Binairo) 보드.
public struct TakuzuBoard: PuzzleBoard {
    public enum Cell: Equatable, Codable, Sendable {
        case empty
        case zero
        case one

        /// 탭 1회의 순환: 빈 칸 → 0 → 1 → 빈 칸
        public var next: Cell {
            switch self {
            case .empty: .zero
            case .zero: .one
            case .one: .empty
            }
        }
    }

    public enum Move: Equatable, Sendable {
        case cycle(GridPosition)
    }

    /// 인접한 두 칸 사이의 힌트 제약 (Tango 스타일).
    /// 비어 있으면 클래식 타쿠즈다.
    public struct Constraint: Equatable, Codable, Sendable {
        public enum Kind: Equatable, Codable, Sendable {
            /// 두 칸이 같아야 한다 (=)
            case equal
            /// 두 칸이 달라야 한다 (×)
            case different
        }

        public let a: GridPosition
        public let b: GridPosition
        public let kind: Kind

        public init(a: GridPosition, b: GridPosition, kind: Kind) {
            self.a = a
            self.b = b
            self.kind = kind
        }
    }

    public let size: Int
    /// 처음부터 주어진 칸. 수정 불가.
    public let givenMask: [[Bool]]
    public let constraints: [Constraint]
    public var cells: [[Cell]]

    public subscript(_ position: GridPosition) -> Cell {
        get { cells[position.row][position.col] }
        set { cells[position.row][position.col] = newValue }
    }

    public func isGiven(_ position: GridPosition) -> Bool {
        givenMask[position.row][position.col]
    }

    public var rows: [[Cell]] { cells }

    public var columns: [[Cell]] {
        (0..<size).map { col in (0..<size).map { row in cells[row][col] } }
    }
}

extension TakuzuBoard {
    /// 문자열 표기로 보드 생성. '0'/'1'은 주어진 칸, '.'은 빈 칸.
    /// 퍼즐 데이터 정의와 테스트에 쓴다.
    public init(lines: [String], constraints: [Constraint] = []) {
        let size = lines.count
        precondition(lines.allSatisfy { $0.count == size }, "정사각 보드여야 한다")

        var cells = [[Cell]]()
        var givenMask = [[Bool]]()
        for line in lines {
            var rowCells = [Cell]()
            var rowGiven = [Bool]()
            for char in line {
                switch char {
                case "0": rowCells.append(.zero); rowGiven.append(true)
                case "1": rowCells.append(.one); rowGiven.append(true)
                default: rowCells.append(.empty); rowGiven.append(false)
                }
            }
            cells.append(rowCells)
            givenMask.append(rowGiven)
        }
        self.size = size
        self.givenMask = givenMask
        self.constraints = constraints
        self.cells = cells
    }
}
