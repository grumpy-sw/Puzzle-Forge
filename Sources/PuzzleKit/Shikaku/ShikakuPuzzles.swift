/// 손으로 만든 고정 퍼즐. Generator가 생기기 전까지의 데이터 소스.
public enum ShikakuPuzzles {
    /// 6×6 샘플. 풀이 분할:
    /// ┌──────┬──────┐
    /// │ 6    │ 6    │  rows 0-1: cols 0-2 / cols 3-5
    /// ├───┬──┴──────┤
    /// │ 4 │ 8       │  rows 2-3: cols 0-1 / cols 2-5
    /// ├───┴─────┬───┤
    /// │ 8       │ 4 │  rows 4-5: cols 0-3 / cols 4-5
    /// └─────────┴───┘
    public static let sample = ShikakuBoard(
        size: 6,
        clues: [
            .init(position: GridPosition(row: 0, col: 1), area: 6),
            .init(position: GridPosition(row: 1, col: 4), area: 6),
            .init(position: GridPosition(row: 2, col: 0), area: 4),
            .init(position: GridPosition(row: 3, col: 3), area: 8),
            .init(position: GridPosition(row: 4, col: 2), area: 8),
            .init(position: GridPosition(row: 5, col: 5), area: 4),
        ]
    )
}
