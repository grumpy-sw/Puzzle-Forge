/// 내장 슬리더링크 퍼즐 모음. 콘텐츠 누락 시 폴백으로 쓰인다.
public enum SlitherlinkPuzzles {

    /// 5×5, 유일해. 난이도: 입문.
    ///
    /// PuzzleForge `emit-slitherlink 5 5000001`로 생성·검증한 보드(유일해).
    /// 풀이 고리는 생성 시 확인됨.
    public static let sample = SlitherlinkBoard(
        size: 5,
        clues: [
            .init(position: .init(row: 0, col: 0), count: 1),
            .init(position: .init(row: 0, col: 1), count: 2),
            .init(position: .init(row: 0, col: 4), count: 2),
            .init(position: .init(row: 1, col: 1), count: 3),
            .init(position: .init(row: 1, col: 2), count: 3),
            .init(position: .init(row: 1, col: 4), count: 1),
            .init(position: .init(row: 2, col: 1), count: 2),
            .init(position: .init(row: 3, col: 0), count: 1),
            .init(position: .init(row: 3, col: 1), count: 3),
            .init(position: .init(row: 3, col: 2), count: 2),
            .init(position: .init(row: 3, col: 3), count: 2),
            .init(position: .init(row: 4, col: 2), count: 1),
            .init(position: .init(row: 4, col: 3), count: 2),
        ]
    )
}
