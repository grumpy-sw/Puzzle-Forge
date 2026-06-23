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
}
