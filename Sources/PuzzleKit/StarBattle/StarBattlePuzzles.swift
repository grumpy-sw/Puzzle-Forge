/// 손제작 Star Battle 퍼즐 (콘텐츠 누락 시 폴백 등).
public enum StarBattlePuzzles {
    /// 5×5, 별 1개(K=1), 5개 영역. 정답 별 배치(참고):
    ///   (0,0) (1,2) (2,4) (3,1) (4,3)
    /// 영역은 각 별을 시드로 한 보로노이 분할(각 영역이 별 하나를 정확히 포함).
    public static let sample = StarBattleBoard(
        size: 5,
        stars: 1,
        regions: [
            [0, 0, 1, 1, 2],
            [0, 1, 1, 1, 2],
            [0, 3, 1, 2, 2],
            [3, 3, 3, 4, 2],
            [3, 3, 4, 4, 4],
        ]
    )
}
