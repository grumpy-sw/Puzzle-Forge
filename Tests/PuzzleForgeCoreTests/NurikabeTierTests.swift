import Testing
import PuzzleKit
@testable import PuzzleForgeCore

/// 누리카베 5티어(StageTier) → 보드 크기 매핑과 생성기 정직성.
/// 분류는 순수 기하(크기가 곧 티어) — `nurikabeTier`가 샘플 폴백(5×5)을 걸러낸다.
struct NurikabeTierTests {

    @Test
    func tierClassifierIsInverseOfSpec() {
        for tier in StageTier.allCases {
            let size = StandardContent.nurikabeSpec(tier).size
            #expect(StandardContent.nurikabeTier(size: size) == tier)
        }
    }

    @Test
    func tierClassifierRejectsSampleFallback() {
        // 생성기가 시도를 소진하면 5×5 샘플을 돌려준다 — 사다리 밖 크기는 nil(→ 재생성).
        #expect(StandardContent.nurikabeTier(size: NurikabePuzzles.sample.size) == nil)
    }

    @Test
    func tierSizesMatchSpec() {
        #expect(StandardContent.nurikabeSpec(.veryEasy).size == 6)
        #expect(StandardContent.nurikabeSpec(.easy).size == 7)
        #expect(StandardContent.nurikabeSpec(.medium).size == 8)
        #expect(StandardContent.nurikabeSpec(.hard).size == 9)
        #expect(StandardContent.nurikabeSpec(.veryHard).size == 10)
    }

    @Test
    func everyTierHasDistinctSize() {
        let sizes = StageTier.allCases.map { StandardContent.nurikabeSpec($0).size }
        #expect(Set(sizes).count == StageTier.allCases.count)
    }

    /// 생성기 출력은 항상 크기-정상이고 풀 수 있는(해 ≥ 1) 보드다.
    /// (유일해는 변별 보드에선 수율이 낮아 단일 시드로 단정하지 않는다 — 카탈로그가 재생성으로 강제한다.
    ///  여기선 "유효한 누리카베 해가 존재한다"는 구성상 보장만 확인한다.)
    @Test
    func generatorProducesSolvableSizedBoard() {
        let solver = NurikabeSolver()
        let generate = StandardContent.generate(for: .nurikabe)
        var rng = SeededGenerator(seed: 4_000_042)
        let def = generate(.veryEasy, &rng)
        let board = def.nurikabeBoard()
        #expect(board?.size == 6)
        #expect(solver.solutionCount(board!, limit: 1) >= 1)
    }
}
