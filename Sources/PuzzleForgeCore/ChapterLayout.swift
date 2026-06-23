import PuzzleKit

/// 스테이지 난이도 티어 (제품 난이도). 보드 크기 + 추론 깊이의 사다리다.
/// `Difficulty`(생성기·측정기의 3단계 추론 깊이)와 구분된다 — 티어는 크기까지 포함한다.
///
/// 매핑(타쿠즈): veryEasy=4×4·기본 / easy=6×6·기본 / medium=6×6·줄추론 /
/// hard=6×6·가정법 / veryHard=8×8·가정법. (크기↔추론 매핑은 `StandardContent`)
public enum StageTier: String, CaseIterable, Sendable {
    case veryEasy
    case easy
    case medium
    case hard
    case veryHard
}

/// 한 챕터의 난이도 구성(뼈대). 실제 퍼즐 생성과 분리된 순수 값이라 생성기 없이 테스트된다.
///
/// 확정 사양: 챕터당 20문제, veryEasy 2 / easy 3 / medium 6 / hard 6 / veryHard 3,
/// **모든 챕터 동일 프로필**. 한 챕터 안에서는 쉬운 티어 → 어려운 티어 순으로 배치한다.
/// 튜토리얼은 이 레이아웃에 포함되지 않는다 — 손작성 `tutorial-{kind}.json`이 담당한다.
public struct ChapterLayout: Equatable, Sendable {
    public let veryEasy: Int
    public let easy: Int
    public let medium: Int
    public let hard: Int
    public let veryHard: Int

    public init(veryEasy: Int = 2, easy: Int = 3, medium: Int = 6, hard: Int = 6, veryHard: Int = 3) {
        self.veryEasy = veryEasy
        self.easy = easy
        self.medium = medium
        self.hard = hard
        self.veryHard = veryHard
    }

    /// 확정 사양(20문제, 2/3/6/6/3).
    public static let standard = ChapterLayout()

    /// 한 챕터의 총 문제 수.
    public var stageCount: Int { veryEasy + easy + medium + hard + veryHard }

    /// 스테이지 순서대로의 티어 배열 (index 0 = 첫 스테이지). 쉬운 티어부터.
    public func tiers() -> [StageTier] {
        Array(repeating: .veryEasy, count: veryEasy)
            + Array(repeating: .easy, count: easy)
            + Array(repeating: .medium, count: medium)
            + Array(repeating: .hard, count: hard)
            + Array(repeating: .veryHard, count: veryHard)
    }

    /// 1-based 스테이지 번호 → 티어. 범위를 벗어나면 nil.
    public func tier(forStage stageNumber: Int) -> StageTier? {
        let all = tiers()
        guard stageNumber >= 1, stageNumber <= all.count else { return nil }
        return all[stageNumber - 1]
    }
}
