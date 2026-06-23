/// 손제작 Easy as ABC 퍼즐 (콘텐츠 누락 시 폴백 등).
public enum EasyAsABCPuzzles {
    /// 4×4, 글자 3종(A=0,B=1,C=2). 순환 라틴 배치의 가장자리 단서를 전부 준다.
    /// 정답(참고):
    ///   A B C .
    ///   B C . A
    ///   C . A B
    ///   . A B C
    /// 단서는 각 변의 "처음 보이는 글자"다 (Solver 테스트가 유일해를 검증한다).
    public static let sample = EasyAsABCBoard(
        size: 4,
        letters: 3,
        top:    [0, 1, 2, 0],   // A B C A
        bottom: [2, 0, 1, 2],   // C A B C
        left:   [0, 1, 2, 0],   // A B C A
        right:  [2, 0, 1, 2]    // C A B C
    )
}
