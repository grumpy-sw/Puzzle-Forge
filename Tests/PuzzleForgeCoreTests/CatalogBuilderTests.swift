import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct CatalogBuilderTests {
    // 빠른 테스트를 위해 작은 레이아웃 (티어 3개 × 1문제 = 챕터당 3문제, 6×6만 써서 빠름)
    let builder = CatalogBuilder(
        chapterCount: 2,
        layout: ChapterLayout(veryEasy: 0, easy: 1, medium: 1, hard: 1, veryHard: 0)
    )

    @Test
    func everyStageIsUniqueAndHasCorrectID() {
        let kind = PuzzleKind.takuzu
        let catalog = builder.buildCatalog(
            kind: kind,
            baseSeed: StandardContent.baseSeed(for: kind),
            generate: StandardContent.generate(for: kind),
            verify: StandardContent.verify(for: kind)
        )

        // 튜토리얼 챕터 없음 — 생성 챕터 1,2만
        #expect(catalog.chapters.map(\.chapter) == [1, 2])
        #expect(catalog.chapters.allSatisfy { $0.stages.count == 3 })

        let solver = TakuzuSolver()
        for chapter in catalog.chapters {
            for stage in chapter.stages {
                let expectedID = PuzzleID.level(kind: kind, chapter: chapter.chapter, index: stage.index).rawValue
                #expect(stage.definition.id == expectedID)
                let board = stage.definition.takuzuBoard()
                #expect(board != nil)
                #expect(solver.hasUniqueSolution(board!), "\(expectedID) 유일해 실패")
            }
        }
    }

    @Test
    func chaptersShareIdenticalDifficultyProfile() {
        let kind = PuzzleKind.takuzu
        let catalog = builder.buildCatalog(
            kind: kind,
            baseSeed: StandardContent.baseSeed(for: kind),
            generate: StandardContent.generate(for: kind),
            verify: StandardContent.verify(for: kind)
        )
        // 모든 챕터가 동일한 난이도 순서를 가진다 (easy → medium → hard)
        let profiles = catalog.chapters.map { $0.stages.map(\.definition.difficulty) }
        #expect(profiles.allSatisfy { $0 == ["easy", "medium", "hard"] })
    }

    @Test
    func catalogIsReproducible() {
        let kind = PuzzleKind.shikaku
        func build() -> StageCatalogFile {
            builder.buildCatalog(
                kind: kind,
                baseSeed: StandardContent.baseSeed(for: kind),
                generate: StandardContent.generate(for: kind),
                verify: StandardContent.verify(for: kind)
            )
        }
        #expect(build() == build())
    }

    @Test
    func easyStageHasAtLeastAsManyGivensAsHard() {
        let kind = PuzzleKind.takuzu
        let catalog = builder.buildCatalog(
            kind: kind,
            baseSeed: StandardContent.baseSeed(for: kind),
            generate: StandardContent.generate(for: kind),
            verify: StandardContent.verify(for: kind)
        )
        // 챕터 내 easy(첫 스테이지)가 hard(마지막 스테이지)보다 단서가 많아야 한다
        let chapter = catalog.chapters[0]
        let easyGivens = givenCount(chapter.stages.first!.definition)
        let hardGivens = givenCount(chapter.stages.last!.definition)
        #expect(easyGivens >= hardGivens)
    }

    private func givenCount(_ definition: PuzzleDefinition) -> Int {
        definition.takuzuBoard()?.givenMask.flatMap { $0 }.count { $0 } ?? 0
    }

    @Test
    func dailyPoolIsVerified() {
        let kind = PuzzleKind.hashi
        let pool = builder.buildDailyPool(
            kind: kind, count: 3,
            baseSeed: StandardContent.baseSeed(for: kind),
            generate: StandardContent.generate(for: kind),
            verify: StandardContent.verify(for: kind)
        )
        #expect(pool.puzzles.count == 3)
        let solver = HashiSolver()
        for puzzle in pool.puzzles {
            #expect(solver.hasUniqueSolution(puzzle.hashiBoard()!))
        }
    }
}
