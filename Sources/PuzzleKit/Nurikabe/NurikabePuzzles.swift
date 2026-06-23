/// 손제작 누리카베 퍼즐 (콘텐츠 누락 시 폴백 등).
public enum NurikabePuzzles {
    /// 5×5 폴백 샘플. 단서가 모두 1칸 섬이라 나머지는 전부 바다로 강제된다(유일해).
    /// 단서를 (짝수,짝수) 격자에 두어 2×2 바다 블록이 생기지 않는다.
    public static let sample = NurikabeBoard(
        size: 5,
        clues: [
            .init(position: .init(row: 0, col: 0), count: 1),
            .init(position: .init(row: 0, col: 2), count: 1),
            .init(position: .init(row: 0, col: 4), count: 1),
            .init(position: .init(row: 2, col: 0), count: 1),
            .init(position: .init(row: 2, col: 2), count: 1),
            .init(position: .init(row: 2, col: 4), count: 1),
            .init(position: .init(row: 4, col: 0), count: 1),
            .init(position: .init(row: 4, col: 2), count: 1),
            .init(position: .init(row: 4, col: 4), count: 1),
        ]
    )
}
