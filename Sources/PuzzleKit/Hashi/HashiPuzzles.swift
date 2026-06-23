/// 내장 하시 퍼즐 모음.
public enum HashiPuzzles {

    /// 9개 섬, 5×5 격자. 난이도: 입문.
    ///
    /// 레이아웃 (행·열 인덱스 기준):
    ///   2 · 3 · 2
    ///   · · · · ·
    ///   3 · 4 · 3
    ///   · · · · ·
    ///   2 · 3 · 2
    ///
    /// 유일해:
    ///   H(0,0)↔(0,2):1  H(0,2)↔(0,4):1
    ///   V(0,0)↔(2,0):1  V(0,2)↔(2,2):1  V(0,4)↔(2,4):1
    ///   H(2,0)↔(2,2):1  H(2,2)↔(2,4):1
    ///   V(2,0)↔(4,0):1  V(2,2)↔(4,2):1  V(2,4)↔(4,4):1
    ///   H(4,0)↔(4,2):1  H(4,2)↔(4,4):1
    public static let sample = HashiBoard(
        size: 5,
        islands: [
            .init(position: .init(row: 0, col: 0), required: 2),
            .init(position: .init(row: 0, col: 2), required: 3),
            .init(position: .init(row: 0, col: 4), required: 2),
            .init(position: .init(row: 2, col: 0), required: 3),
            .init(position: .init(row: 2, col: 2), required: 4),
            .init(position: .init(row: 2, col: 4), required: 3),
            .init(position: .init(row: 4, col: 0), required: 2),
            .init(position: .init(row: 4, col: 2), required: 3),
            .init(position: .init(row: 4, col: 4), required: 2),
        ]
    )

    /// 12개 섬, 7×7 격자. 난이도: 보통.
    ///
    /// 레이아웃:
    ///   3 · 3 · 3 · 2
    ///   · · · · · · ·
    ///   2 · 2 · 2 · 1
    ///   · · · · · · ·
    ///   3 · 3 · 3 · 2
    ///   · · · · · · ·
    ///   2 · 2 · 2 · 1
    public static let medium = HashiBoard(
        size: 7,
        islands: [
            .init(position: .init(row: 0, col: 0), required: 3),
            .init(position: .init(row: 0, col: 2), required: 3),
            .init(position: .init(row: 0, col: 4), required: 3),
            .init(position: .init(row: 0, col: 6), required: 2),
            .init(position: .init(row: 2, col: 0), required: 2),
            .init(position: .init(row: 2, col: 2), required: 2),
            .init(position: .init(row: 2, col: 4), required: 2),
            .init(position: .init(row: 2, col: 6), required: 1),
            .init(position: .init(row: 4, col: 0), required: 3),
            .init(position: .init(row: 4, col: 2), required: 3),
            .init(position: .init(row: 4, col: 4), required: 3),
            .init(position: .init(row: 4, col: 6), required: 2),
            .init(position: .init(row: 6, col: 0), required: 2),
            .init(position: .init(row: 6, col: 2), required: 2),
            .init(position: .init(row: 6, col: 4), required: 2),
            .init(position: .init(row: 6, col: 6), required: 1),
        ]
    )
}
