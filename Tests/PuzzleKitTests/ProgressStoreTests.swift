import Testing
import PuzzleKit

struct ProgressStoreTests {
    private func session() -> AnyPuzzleSession {
        .takuzu(PuzzleSession(board: TakuzuBoard(lines: ["01", "10"])))
    }

    @Test
    func clearLevelProgressKeepsDailyRemovesLevels() {
        let levelID = PuzzleID.level(kind: .takuzu, chapter: 1, index: 1)
        let dailyID = PuzzleID.daily(day: "2026-06-14", kind: .takuzu)
        var store = ProgressStore(sessions: [
            levelID.rawValue: session(),
            dailyID.rawValue: session(),
        ])

        store.clearLevelProgress()

        #expect(store[levelID] == nil)
        #expect(store[dailyID] != nil)
    }

    @Test
    func pruneDailyKeepsLevelsAndToday() {
        let levelID = PuzzleID.level(kind: .takuzu, chapter: 1, index: 1)
        let todayDaily = PuzzleID.daily(day: "2026-06-14", kind: .takuzu)
        let oldDaily = PuzzleID.daily(day: "2026-06-13", kind: .takuzu)
        var store = ProgressStore(sessions: [
            levelID.rawValue: session(),
            todayDaily.rawValue: session(),
            oldDaily.rawValue: session(),
        ])

        store.pruneDailySessions(keeping: "2026-06-14")

        #expect(store[levelID] != nil)
        #expect(store[todayDaily] != nil)
        #expect(store[oldDaily] == nil)
    }
}
