/// 손으로 만든 고정 퍼즐. Generator가 생기기 전까지의 데이터 소스.
public enum TakuzuPuzzles {
    /// 6×6 샘플. 풀이:
    /// 010101 / 101010 / 011010 / 100101 / 010110 / 101001
    public static let sample = TakuzuBoard(
        lines: [
            "0...0.",
            ".0..1.",
            "0.10..",
            "1..1..",
            "..0.1.",
            ".0...1",
        ],
        constraints: [
            // 정답 기준: (0,2)=0 vs (0,3)=1 → 다름
            .init(a: GridPosition(row: 0, col: 2), b: GridPosition(row: 0, col: 3), kind: .different),
            // (2,1)=1 vs (2,2)=1 → 같음
            .init(a: GridPosition(row: 2, col: 1), b: GridPosition(row: 2, col: 2), kind: .equal),
            // (4,3)=1 vs (4,4)=1 → 같음 (가로)
            .init(a: GridPosition(row: 4, col: 3), b: GridPosition(row: 4, col: 4), kind: .equal),
            // (3,5)=1 vs (4,5)=0 → 다름 (세로)
            .init(a: GridPosition(row: 3, col: 5), b: GridPosition(row: 4, col: 5), kind: .different),
        ]
    )
}
