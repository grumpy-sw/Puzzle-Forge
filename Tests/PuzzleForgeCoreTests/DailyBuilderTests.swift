import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct DailyBuilderTests {
    let builder = DailyBuilder()

    @Test
    func buildsVerifiedRotatedPuzzles() {
        let file = builder.build(day: "2026-06-15")
        #expect(file.day == "2026-06-15")

        // 종류가 4개라 그날 3종을 회전 선택한다 (dailyRotation).
        let expected = PuzzleKind.dailyRotation(daySeed: 20_260_615)
        #expect(file.kinds.count == 3)
        #expect(Set(file.kinds) == Set(expected))

        // 실린 종류는 모두 유일해 검증을 통과한다 (종류 무관하게).
        for kind in expected {
            let def = file.definition(for: kind)
            #expect(def != nil)
            #expect(StandardContent.verify(for: kind)(def!), "\(kind) 유일해 실패")
        }
    }

    @Test
    func idsCarryTheDay() {
        let file = builder.build(day: "2026-06-15")
        #expect(file.definition(for: .takuzu)?.id == "daily-2026-06-15-takuzu")
    }

    @Test
    func sameDayIsReproducible() {
        #expect(builder.build(day: "2026-06-15") == builder.build(day: "2026-06-15"))
    }

    @Test
    func differentDaysDiffer() {
        let a = builder.build(day: "2026-06-15")
        let b = builder.build(day: "2026-06-16")
        #expect(a.definition(for: .takuzu) != b.definition(for: .takuzu))
    }

    // MARK: - 노브 (종 수 / 구성 / 난이도)

    /// 기본 난이도 풀은 [hard, veryHard] — 실린 모든 퍼즐의 난이도가 둘 중 하나다.
    @Test
    func defaultDifficultyIsHardOrVeryHard() {
        let file = builder.build(day: "2026-06-15")
        for def in file.puzzles {
            #expect(def.difficulty == "hard" || def.difficulty == "veryHard", "예상 밖 난이도 \(def.difficulty ?? "nil")")
        }
    }

    /// 종류를 직접 지정하면 그 종류만 순서대로 싣는다.
    @Test
    func explicitKindsAreUsedInOrder() {
        let file = builder.build(day: "2026-06-15", kinds: [.shikaku, .hitori])
        #expect(file.kinds == [.shikaku, .hitori])
    }

    /// kindCount 를 바꾸면 회전 선택 개수가 바뀐다.
    @Test
    func kindCountControlsRotationSize() {
        let file = builder.build(day: "2026-06-15", kindCount: 2)
        #expect(file.kinds.count == 2)
        #expect(Set(file.kinds) == Set(PuzzleKind.dailyRotation(daySeed: 20_260_615, limit: 2)))
    }

    /// 티어 풀이 하나면 그 티어로 고정된다.
    @Test
    func singleTierPoolFixesDifficulty() {
        let file = builder.build(day: "2026-06-15", kinds: [.shikaku], tiers: [.veryHard])
        #expect(file.definition(for: .shikaku)?.difficulty == "veryHard")
    }

    /// 같은 입력이면 퍼즐마다의 랜덤 티어 선택까지 재현된다.
    @Test
    func perPuzzleTierIsReproducible() {
        let a = builder.build(day: "2026-06-15", tiers: [.hard, .veryHard])
        let b = builder.build(day: "2026-06-15", tiers: [.hard, .veryHard])
        #expect(a == b)
    }
}
