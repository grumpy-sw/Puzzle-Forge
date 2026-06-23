import Testing
import PuzzleKit

struct PuzzleContentTests {
    private func sampleContent() -> PuzzleContent {
        let board = TakuzuBoard(lines: ["01", "10"])
        let c0s1 = PuzzleDefinition.make(from: board, id: PuzzleID.level(kind: .takuzu, chapter: 0, index: 1).rawValue)
        let catalog = StageCatalogFile(kind: .takuzu, chapters: [
            .init(chapter: 0, title: "튜토리얼", stages: [.init(index: 1, definition: c0s1)]),
        ])
        let pool = DailyPoolFile(kind: .takuzu, puzzles: [
            PuzzleDefinition.make(from: board, id: "p0"),
            PuzzleDefinition.make(from: TakuzuBoard(lines: ["10", "01"]), id: "p1"),
        ])
        return PuzzleContent(stageCatalogs: [catalog], dailyPools: [pool])
    }

    @Test
    func looksUpStageByID() {
        let content = sampleContent()
        let id = PuzzleID.level(kind: .takuzu, chapter: 0, index: 1)
        #expect(content.stageDefinition(for: id)?.id == id.rawValue)
        #expect(content.stageDefinition(for: .level(kind: .takuzu, chapter: 9, index: 9)) == nil)
    }

    @Test
    func dailySelectionIsDeterministicByDaySeed() {
        let content = sampleContent()
        // 풀 크기 2: 짝수 시드 → p0, 홀수 시드 → p1
        #expect(content.dailyDefinition(kind: .takuzu, daySeed: 100)?.id == "p0")
        #expect(content.dailyDefinition(kind: .takuzu, daySeed: 101)?.id == "p1")
        // 같은 시드면 항상 같은 결과
        #expect(content.dailyDefinition(kind: .takuzu, daySeed: 100)?.id
                == content.dailyDefinition(kind: .takuzu, daySeed: 100)?.id)
    }

    @Test
    func missingKindReturnsNilOrEmpty() {
        let content = sampleContent()
        #expect(content.chapters(for: .hashi).isEmpty)
        #expect(content.dailyDefinition(kind: .hashi, daySeed: 1) == nil)
    }

    @Test
    func dailyKindsLimitedToThree() {
        let content = sampleContent()
        // 풀이 takuzu 하나뿐 → 1개
        #expect(content.dailyKinds(daySeed: 1) == [.takuzu])
    }
}
