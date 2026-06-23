/// Hitori 보드.
///
/// N×N 격자에 숫자가 채워져 있고(단서), 플레이어는 일부 칸을 칠해(shaded) 가린다.
/// 목표는 칠하기를 통해:
///  1. 각 가로줄·세로줄에서 칠하지 않은(흰) 칸의 숫자가 중복되지 않게,
///  2. 칠한 칸끼리 가로·세로로 맞붙지 않게,
///  3. 흰 칸 전체가 하나로 (가로·세로로) 이어지게
/// 만드는 것이다.
///
/// 칸 상태(`Mark`)는 칠하기 위에 얹는 메모 레이어다 — 숫자(`numbers`)는 불변 단서이고,
/// 플레이어는 `marks`만 바꾼다. `circle`은 "이 칸은 흰 칸으로 확정"이라는 메모일 뿐
/// 완료 판정엔 흰 칸과 동일하게 취급한다.
///
/// 보드는 값 타입 스냅샷이라 Undo가 통째 복사다. 최대 10×10=100칸으로 가볍다.
public struct HitoriBoard: PuzzleBoard {
    /// 칸의 상태.
    public enum Mark: Int, Equatable, Codable, Sendable {
        /// 손대지 않은 흰 칸.
        case normal
        /// 칠해서 가린 칸.
        case shaded
        /// 흰 칸으로 확정 표시한 메모(완료 판정엔 흰 칸과 동일).
        case circle

        /// 탭 1회의 순환: 흰 칸 → 칠하기 → 흰 칸 확정(메모) → 흰 칸.
        public var next: Mark {
            switch self {
            case .normal: .shaded
            case .shaded: .circle
            case .circle: .normal
            }
        }

        /// 완료 판정상 흰 칸으로 보는가(normal·circle은 흰 칸).
        public var isWhite: Bool { self != .shaded }
    }

    public enum Move: Equatable, Sendable {
        /// 이 칸의 마크를 한 단계 순환시킨다.
        case toggle(GridPosition)
    }

    public let size: Int
    /// 칸의 숫자 단서. `numbers[row][col]` (1‥size 범위가 일반적이나 강제하진 않는다).
    public let numbers: [[Int]]
    public var marks: [[Mark]]

    public init(
        size: Int,
        numbers: [[Int]],
        marks: [[Mark]]? = nil
    ) {
        self.size = size
        self.numbers = numbers
        self.marks = marks ?? [[Mark]](repeating: [Mark](repeating: .normal, count: size), count: size)
    }

    public subscript(_ position: GridPosition) -> Mark {
        get { marks[position.row][position.col] }
        set { marks[position.row][position.col] = newValue }
    }

    public func mark(at position: GridPosition) -> Mark {
        marks[position.row][position.col]
    }

    public func number(at position: GridPosition) -> Int {
        numbers[position.row][position.col]
    }

    /// 보드 안의 좌표인가.
    public func contains(_ position: GridPosition) -> Bool {
        (0..<size).contains(position.row) && (0..<size).contains(position.col)
    }
}

// MARK: - Codable / Equatable (모든 저장 프로퍼티가 값이라 합성으로 충분)

extension HitoriBoard: Codable {}
