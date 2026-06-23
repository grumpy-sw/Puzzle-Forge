import Testing
import PuzzleKit

struct PuzzleIDTests {
    @Test
    func levelChapterParsesFromID() {
        #expect(PuzzleID.level(kind: .takuzu, chapter: 0, index: 1).levelChapter == 0)
        #expect(PuzzleID.level(kind: .shikaku, chapter: 3, index: 12).levelChapter == 3)
    }

    @Test
    func dailyIDHasNoLevelChapter() {
        #expect(PuzzleID.daily(day: "2026-06-14", kind: .hashi).levelChapter == nil)
    }

    @Test
    func levelIndexParsesFromID() {
        #expect(PuzzleID.level(kind: .takuzu, chapter: 1, index: 1).levelIndex == 1)
        #expect(PuzzleID.level(kind: .shikaku, chapter: 3, index: 12).levelIndex == 12)
        #expect(PuzzleID.daily(day: "2026-06-14", kind: .hashi).levelIndex == nil)
    }

    @Test
    func dailyAndLevelClassification() {
        let daily = PuzzleID.daily(day: "2026-06-14", kind: .takuzu)
        #expect(daily.isDaily)
        #expect(daily.isDaily(on: "2026-06-14"))
        #expect(!daily.isDaily(on: "2026-06-13"))
        #expect(!PuzzleID.level(kind: .takuzu, chapter: 0, index: 1).isDaily)
    }
}
