import Testing
import PuzzleKit
@testable import PuzzleForgeCore

struct StarBattleGeneratorTests {
    let solver = StarBattleSolver()

    @Test
    func tierClassifierIsInverseOfSpec() {
        for tier in StageTier.allCases {
            let spec = StandardContent.starBattleSpec(tier)
            #expect(StandardContent.starBattleTier(size: spec.size, stars: spec.stars) == tier)
        }
    }

    @Test
    func tierClassifierRejectsSampleFallback() {
        // 생성기가 시도를 소진하면 5×5 1★ 샘플을 돌려주는데, veryEasy 스펙과 같은 기하라서
        // veryEasy로 분류된다 — 다른 티어 요청 시 불일치로 재생성이 걸러낸다.
        let sample = StarBattlePuzzles.sample
        #expect(StandardContent.starBattleTier(size: sample.size, stars: sample.stars) != .veryHard)
    }

    @Test
    func generatedOneStarPuzzleHasUniqueSolution() {
        let generator = StarBattleGenerator(size: 6, stars: 1)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(solver.hasUniqueSolution(board), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func generatedTwoStarPuzzleHasUniqueSolution() {
        let generator = StarBattleGenerator(size: 8, stars: 2)
        for seed in UInt64(1)...10 {
            var rng = SeededGenerator(seed: seed)
            let board = generator.generate(difficulty: .medium, using: &rng)
            #expect(solver.hasUniqueSolution(board), "seed \(seed) 유일해 실패")
        }
    }

    @Test
    func sameSeedProducesSamePuzzle() {
        let generator = StarBattleGenerator(size: 8, stars: 2)
        var rng1 = SeededGenerator(seed: 42)
        var rng2 = SeededGenerator(seed: 42)
        #expect(generator.generate(difficulty: .medium, using: &rng1)
                == generator.generate(difficulty: .medium, using: &rng2))
    }

    @Test
    func regionsPartitionBoardIntoConnectedRegions() {
        // N개의 영역 id(0‥N−1)가 모두 존재하고, 각 영역이 상하좌우로 연결되어 있다.
        let generator = StarBattleGenerator(size: 8, stars: 2)
        var rng = SeededGenerator(seed: 5)
        let board = generator.generate(difficulty: .medium, using: &rng)
        let n = board.size

        var cellsByRegion = [Int: [GridPosition]]()
        for r in 0..<n {
            for c in 0..<n {
                let id = board.regions[r][c]
                #expect((0..<n).contains(id), "영역 id \(id) 범위 밖")
                cellsByRegion[id, default: []].append(GridPosition(row: r, col: c))
            }
        }
        #expect(cellsByRegion.count == n, "영역 수 \(cellsByRegion.count) != \(n)")

        for (id, cells) in cellsByRegion {
            var visited: Set<GridPosition> = [cells[0]]
            var stack = [cells[0]]
            let members = Set(cells)
            while let p = stack.popLast() {
                let neighbors = [
                    GridPosition(row: p.row - 1, col: p.col), GridPosition(row: p.row + 1, col: p.col),
                    GridPosition(row: p.row, col: p.col - 1), GridPosition(row: p.row, col: p.col + 1),
                ]
                for nb in neighbors where members.contains(nb) && !visited.contains(nb) {
                    visited.insert(nb)
                    stack.append(nb)
                }
            }
            #expect(visited.count == cells.count, "영역 \(id) 비연결")
        }
    }
}
