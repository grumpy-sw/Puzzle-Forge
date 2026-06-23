import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct ChapterLayoutTests {

    /// 확정 사양: 20문제, veryEasy 2 / easy 3 / medium 6 / hard 6 / veryHard 3.
    @Test
    func standardLayoutIs20WithFiveTierProfile() {
        let layout = ChapterLayout.standard
        #expect(layout.stageCount == 20)
        #expect(layout.veryEasy == 2)
        #expect(layout.easy == 3)
        #expect(layout.medium == 6)
        #expect(layout.hard == 6)
        #expect(layout.veryHard == 3)
    }

    /// 한 챕터 안은 쉬운 티어 → 어려운 티어 순서로 배치된다.
    @Test
    func tiersAreOrderedEasyToHard() {
        let tiers = ChapterLayout.standard.tiers()
        let expected = Array(repeating: StageTier.veryEasy, count: 2)
            + Array(repeating: .easy, count: 3)
            + Array(repeating: .medium, count: 6)
            + Array(repeating: .hard, count: 6)
            + Array(repeating: .veryHard, count: 3)
        #expect(tiers == expected)
    }

    /// 1-based 스테이지 번호 → 티어 매핑.
    @Test
    func stageNumberMapsToTier() {
        let layout = ChapterLayout.standard
        #expect(layout.tier(forStage: 1) == .veryEasy)
        #expect(layout.tier(forStage: 2) == .veryEasy)
        #expect(layout.tier(forStage: 3) == .easy)
        #expect(layout.tier(forStage: 5) == .easy)
        #expect(layout.tier(forStage: 6) == .medium)
        #expect(layout.tier(forStage: 11) == .medium)
        #expect(layout.tier(forStage: 12) == .hard)
        #expect(layout.tier(forStage: 17) == .hard)
        #expect(layout.tier(forStage: 18) == .veryHard)
        #expect(layout.tier(forStage: 20) == .veryHard)
        #expect(layout.tier(forStage: 0) == nil)
        #expect(layout.tier(forStage: 21) == nil)
    }
}
