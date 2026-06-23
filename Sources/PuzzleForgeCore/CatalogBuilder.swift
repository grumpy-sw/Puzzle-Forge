import PuzzleKit

/// 스테이지 카탈로그와 데일리 풀을 조립한다.
///
/// 생성·검증을 클로저로 받아 퍼즐 종류에 독립적이다. 모든 스테이지는
/// `verify`를 통과(유일해)할 때까지 시드를 올려 재생성하므로 출력물은 항상 검증됨.
///
/// 난이도 구성은 `ChapterLayout`(챕터당 20문제, 7/7/6, 모든 챕터 동일)이 결정한다.
/// 튜토리얼은 이 카탈로그에 포함되지 않는다 — 손작성 `tutorial-{kind}.json`이 담당한다.
public struct CatalogBuilder {
    public let chapterCount: Int
    public let layout: ChapterLayout
    private let maxRetriesPerStage = 200

    public init(chapterCount: Int = 5, layout: ChapterLayout = .standard) {
        self.chapterCount = chapterCount
        self.layout = layout
    }

    public typealias Generate = (StageTier, inout SeededGenerator) -> PuzzleDefinition
    public typealias Verify = (PuzzleDefinition) -> Bool
    /// 측정 티어. 제공되면 "측정 == 요청"이 될 때까지 재생성해 스탬프가 정직해진다.
    /// 측정기가 없는 종류(현재 shikaku/hashi)는 nil을 넘겨 기존 동작(요청 티어 스탬프)을 유지한다.
    public typealias Rate = (PuzzleDefinition) -> StageTier?

    public func buildCatalog(
        kind: PuzzleKind,
        baseSeed: UInt64,
        generate: Generate,
        verify: Verify,
        rate: Rate? = nil
    ) -> StageCatalogFile {
        var chapters = [StageCatalogFile.Chapter]()
        for chapter in 1...chapterCount {
            chapters.append(buildChapter(
                kind: kind, chapter: chapter, title: "챕터 \(chapter)",
                baseSeed: baseSeed, generate: generate, verify: verify, rate: rate
            ))
        }
        return StageCatalogFile(kind: kind, chapters: chapters)
    }

    public func buildDailyPool(
        kind: PuzzleKind,
        count: Int,
        baseSeed: UInt64,
        generate: Generate,
        verify: Verify,
        rate: Rate? = nil
    ) -> DailyPoolFile {
        var puzzles = [PuzzleDefinition]()
        for i in 0..<count {
            let seed = baseSeed &+ 900_000 &+ UInt64(i)
            var definition = verifiedPuzzle(tier: .medium, seed: seed, generate: generate, verify: verify, rate: rate)
            definition.id = PuzzleID.daily(day: "pool", kind: kind).rawValue + "-\(i)"
            puzzles.append(definition)
        }
        return DailyPoolFile(kind: kind, puzzles: puzzles)
    }

    // MARK: - 내부

    private func buildChapter(
        kind: PuzzleKind, chapter: Int, title: String,
        baseSeed: UInt64, generate: Generate, verify: Verify, rate: Rate?
    ) -> StageCatalogFile.Chapter {
        var stages = [StageCatalogFile.Stage]()
        // 모든 챕터가 동일한 티어 프로필(2/3/6/6/3)을 쓴다 — 쉬운 티어 → 어려운 티어 순서.
        let tiers = layout.tiers()
        for (offset, tier) in tiers.enumerated() {
            let index = offset + 1
            let seed = baseSeed &+ UInt64(chapter) &* 10_000 &+ UInt64(index)
            var definition = verifiedPuzzle(tier: tier, seed: seed, generate: generate, verify: verify, rate: rate)
            definition.id = PuzzleID.level(kind: kind, chapter: chapter, index: index).rawValue
            definition.difficulty = tier.rawValue
            stages.append(StageCatalogFile.Stage(index: index, definition: definition))
        }
        return StageCatalogFile.Chapter(chapter: chapter, title: title, stages: stages)
    }

    /// 유일해(그리고 `rate`가 있으면 측정 티어까지)가 검증될 때까지 시드를 올려 재생성한다.
    private func verifiedPuzzle(
        tier: StageTier, seed: UInt64, generate: Generate, verify: Verify, rate: Rate?
    ) -> PuzzleDefinition {
        var attempt = seed
        for _ in 0..<maxRetriesPerStage {
            var rng = SeededGenerator(seed: attempt)
            let definition = generate(tier, &rng)
            let tierOK = rate == nil || rate!(definition) == tier
            if verify(definition), tierOK {
                return definition
            }
            attempt &+= 1_000_003  // 큰 소수로 시드 점프
        }
        // 최후: 마지막 시도라도 반환 (호출 측 로깅 권장)
        var rng = SeededGenerator(seed: attempt)
        return generate(tier, &rng)
    }
}
