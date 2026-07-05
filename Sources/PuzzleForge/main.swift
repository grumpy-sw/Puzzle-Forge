import Foundation
import PuzzleKit
import PuzzleForgeCore

// CLI 진입점.
//
// 사용법:
//   PuzzleForge catalog <outputDir>   — 전체 스테이지 카탈로그 + 데일리 풀 생성 (앱 번들용)
//   PuzzleForge <count> <baseSeed>    — 간단 요약(검증만) 출력

setbuf(stdout, nil)  // 진단 출력을 즉시 흘려보낸다 (파이프/리다이렉트에서도 실시간)

let arguments = CommandLine.arguments

let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys]

if arguments.count > 1, arguments[1] == "catalog" {
    // PuzzleForge catalog <outputDir> [kind] [chapters]
    let outputDir = URL(fileURLWithPath: arguments.count > 2 ? arguments[2] : "Content", isDirectory: true)
    let onlyKind = arguments.count > 3 ? PuzzleKind(rawValue: arguments[3]) : nil
    let chapters = arguments.count > 4 ? (Int(arguments[4]) ?? 5) : 5
    runCatalog(outputDir: outputDir, onlyKind: onlyKind, chapterCount: chapters)
} else if arguments.count > 1, arguments[1] == "daily" {
    // PuzzleForge daily <startDate yyyy-MM-dd> <days> <outputDir>
    //                    [--count N] [--kinds a,b,c] [--tiers hard,veryHard]
    // --kinds 를 주면 그 종류만(순서대로) 싣고 --count 는 무시한다. --tiers 풀에서 퍼즐마다 랜덤 티어.
    let (positional, flags) = parseFlags(Array(arguments.dropFirst(2)))
    let startDate = positional.count > 0 ? positional[0] : isoToday()
    let days = positional.count > 1 ? (Int(positional[1]) ?? 30) : 30
    let outputDir = URL(fileURLWithPath: positional.count > 2 ? positional[2] : "Daily", isDirectory: true)
    let kindCount = flags["count"].flatMap { Int($0) } ?? 3
    let kinds = flags["kinds"].map { $0.split(separator: ",").compactMap { PuzzleKind(rawValue: String($0).lowercased()) } }
    let tiers = flags["tiers"].map { $0.split(separator: ",").compactMap { parseTier(String($0)) } } ?? [.hard, .veryHard]
    runDaily(startDate: startDate, days: days, outputDir: outputDir, kindCount: kindCount, kinds: kinds, tiers: tiers)
} else if arguments.count > 1, arguments[1] == "emit-one" {
    // PuzzleForge emit-one <kind> <tier> [count] [outputDir] [seed]
    // 특정 종류·티어의 유일해 검증된 문제를 count개 생성해 JSON 배열로 저장한다.
    runEmitOne(args: Array(arguments.dropFirst(2)))
} else if arguments.count > 1, arguments[1] == "rate-takuzu" {
    // 진단용: takuzu 6×6 생성기가 난이도별로 실제로 어떤 측정 난이도를 내놓는지 본다.
    let count = arguments.count > 2 ? (Int(arguments[2]) ?? 50) : 50
    let size = arguments.count > 3 ? (Int(arguments[3]) ?? 6) : 6
    let hints = arguments.count > 4 ? (Int(arguments[4]) ?? 8) : 8
    runRateTakuzu(count: count, size: size, hints: hints)
} else if arguments.count > 1, arguments[1] == "verify-takuzu-catalog" {
    // 진단용: 생성된 stages-takuzu.json 의 각 스테이지가 스탬프된 난이도와 측정 난이도가 일치하는지 본다.
    let path = arguments.count > 2 ? arguments[2] : "Resources/Content/stages-takuzu.json"
    runVerifyTakuzuCatalog(path: path)
} else if arguments.count > 1, arguments[1] == "rate-shikaku" {
    // 진단용: shikaku 생성기가 티어별로 실제로 어떤 측정 티어를 내놓는지 분포를 본다.
    let count = arguments.count > 2 ? (Int(arguments[2]) ?? 30) : 30
    runRateShikaku(count: count)
} else if arguments.count > 1, arguments[1] == "verify-shikaku-catalog" {
    // 진단용: stages-shikaku.json 의 스탬프 vs 측정 티어 일치 + 유일해 + 1×1 부재 검사.
    let path = arguments.count > 2 ? arguments[2] : "Resources/Content/stages-shikaku.json"
    runVerifyShikakuCatalog(path: path)
} else if arguments.count > 1, arguments[1] == "rate-hashi" {
    // 진단용: hashi 생성기가 티어별로 실제로 어떤 측정 티어를 내놓는지 분포를 본다.
    let count = arguments.count > 2 ? (Int(arguments[2]) ?? 30) : 30
    runRateHashi(count: count)
} else if arguments.count > 1, arguments[1] == "sweep-hashi" {
    // 진단용: 한 보드 크기에서 섬 수를 바꿔가며 측정 기법 분포를 본다 (밴드 위치 탐색).
    let size = arguments.count > 2 ? (Int(arguments[2]) ?? 7) : 7
    let count = arguments.count > 3 ? (Int(arguments[3]) ?? 40) : 40
    runSweepHashi(size: size, count: count)
} else if arguments.count > 1, arguments[1] == "verify-hashi-catalog" {
    // 진단용: stages-hashi.json 의 스탬프 vs 측정 티어 일치 + 유일해 검사.
    let path = arguments.count > 2 ? arguments[2] : "Resources/Content/stages-hashi.json"
    runVerifyHashiCatalog(path: path)
} else if arguments.count > 1, arguments[1] == "emit-hashi" {
    // 진단용: 5×5 보드 한 장의 섬·유일해·측정기법·해(다리 배치)를 출력 (튜토리얼 보드 고르기).
    let size = arguments.count > 2 ? (Int(arguments[2]) ?? 5) : 5
    let islands = arguments.count > 3 ? (Int(arguments[3]) ?? 6) : 6
    let seed = arguments.count > 4 ? (UInt64(arguments[4]) ?? 1) : 1
    runEmitHashi(size: size, islands: islands, seed: seed)
} else if arguments.count > 1, arguments[1] == "emit-takuzu" {
    // 진단용: 보드 한 장의 givens/solution/rating/empties 를 출력 (튜토리얼 보드 고르기).
    let size = arguments.count > 2 ? (Int(arguments[2]) ?? 6) : 6
    let difficulty = arguments.count > 3 ? (Difficulty(rawValue: arguments[3]) ?? .easy) : .easy
    let seed = arguments.count > 4 ? (UInt64(arguments[4]) ?? 1) : 1
    runEmitTakuzu(size: size, difficulty: difficulty, seed: seed)
} else if arguments.count > 1, arguments[1] == "rate-nurikabe" {
    // 진단용: 누리카베 생성기가 티어별로 내놓는 유일해 수율·섬 통계를 본다.
    let count = arguments.count > 2 ? (Int(arguments[2]) ?? 30) : 30
    runRateNurikabe(count: count)
} else if arguments.count > 1, arguments[1] == "sweep-nurikabe" {
    // 진단용: 한 보드 크기에서 (바다 비율 × 최대 섬 크기)를 바꿔가며 유일해 수율·시간을 본다.
    let size = arguments.count > 2 ? (Int(arguments[2]) ?? 8) : 8
    let count = arguments.count > 3 ? (Int(arguments[3]) ?? 20) : 20
    runSweepNurikabe(size: size, count: count)
} else if arguments.count > 1, arguments[1] == "verify-nurikabe-catalog" {
    // 진단용: stages-nurikabe.json 의 전 스테이지 유일해 + 크기 일치 검사.
    let path = arguments.count > 2 ? arguments[2] : "Resources/Content/stages-nurikabe.json"
    runVerifyNurikabeCatalog(path: path)
} else if arguments.count > 1, arguments[1] == "rate-slitherlink" {
    // 진단용: 슬리더링크 생성기가 티어별로 내놓는 유일해 수율·단서 통계·생성 시간을 본다.
    let count = arguments.count > 2 ? (Int(arguments[2]) ?? 20) : 20
    runRateSlitherlink(count: count)
} else if arguments.count > 1, arguments[1] == "verify-slitherlink-catalog" {
    // 진단용: stages-slitherlink.json 의 전 스테이지 유일해 + 크기 일치 검사.
    let path = arguments.count > 2 ? arguments[2] : "Resources/Content/stages-slitherlink.json"
    runVerifySlitherlinkCatalog(path: path)
} else if arguments.count > 1, arguments[1] == "emit-slitherlink" {
    // 진단용: 보드 한 장의 단서·유일해를 출력 (샘플·튜토리얼 보드 고르기).
    let size = arguments.count > 2 ? (Int(arguments[2]) ?? 5) : 5
    let seed = arguments.count > 3 ? (UInt64(arguments[3]) ?? 1) : 1
    runEmitSlitherlink(size: size, seed: seed)
} else if arguments.count > 1, arguments[1] == "rate-easyasabc" {
    // 진단용: Easy as ABC 생성기가 티어별로 내놓는 유일해 수율·단서 통계·생성 시간을 본다.
    let count = arguments.count > 2 ? (Int(arguments[2]) ?? 20) : 20
    runRateEasyAsABC(count: count)
} else if arguments.count > 1, arguments[1] == "verify-easyasabc-catalog" {
    // 진단용: stages-easyasabc.json 의 전 스테이지 유일해 + 크기·글자 수 일치 검사.
    let path = arguments.count > 2 ? arguments[2] : "Resources/Content/stages-easyasabc.json"
    runVerifyEasyAsABCCatalog(path: path)
} else if arguments.count > 1, arguments[1] == "rate-starbattle" {
    // 진단용: Star Battle 생성기가 티어별로 내놓는 유일해 수율·생성 시간을 본다.
    let count = arguments.count > 2 ? (Int(arguments[2]) ?? 20) : 20
    runRateStarBattle(count: count)
} else if arguments.count > 1, arguments[1] == "verify-starbattle-catalog" {
    // 진단용: stages-starbattle.json 의 전 스테이지 유일해 + 크기·별 수 일치 검사.
    let path = arguments.count > 2 ? arguments[2] : "Resources/Content/stages-starbattle.json"
    runVerifyStarBattleCatalog(path: path)
} else if arguments.count > 1, arguments[1] == "rate-hitori" {
    // 진단용: Hitori 생성기가 티어별로 내놓는 유일해 수율·칠하기 밀도·생성 시간을 본다.
    let count = arguments.count > 2 ? (Int(arguments[2]) ?? 20) : 20
    runRateHitori(count: count)
} else if arguments.count > 1, arguments[1] == "sweep-hitori" {
    // 진단용: 한 보드 크기에서 초기 칠하기 밀도를 바꿔가며 유일해 수율·시간을 본다.
    let size = arguments.count > 2 ? (Int(arguments[2]) ?? 6) : 6
    let count = arguments.count > 3 ? (Int(arguments[3]) ?? 20) : 20
    runSweepHitori(size: size, count: count)
} else if arguments.count > 1, arguments[1] == "verify-hitori-catalog" {
    // 진단용: stages-hitori.json 의 전 스테이지 유일해 + 크기 일치 검사.
    let path = arguments.count > 2 ? arguments[2] : "Resources/Content/stages-hitori.json"
    runVerifyHitoriCatalog(path: path)
} else {
    runSummary()
}

// MARK: - Hitori 진단

func runRateHitori(count: Int) {
    let solver = HitoriSolver()
    let generate = StandardContent.generate(for: .hitori)
    print("PuzzleForge — rate-hitori, \(count) per requested tier\n")
    for tier in StageTier.allCases {
        var unique = 0
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for i in 0..<count {
                var rng = SeededGenerator(seed: 27_000_000 &+ UInt64(i))
                let def = generate(tier, &rng)
                guard let board = def.hitoriBoard() else { continue }
                if solver.solutionCount(board, limit: 2) == 1 { unique += 1 }
            }
        }
        let spec = StandardContent.hitoriSpec(tier)
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print(String(format: "  %@ %dx%d → unique %d/%d  (%.2fs, %.1fms/개)",
                     tier.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0),
                     spec.size, spec.size, unique, count, seconds,
                     count > 0 ? seconds * 1000 / Double(count) : 0))
    }
    print("\nDone.")
}

func runSweepHitori(size: Int, count: Int) {
    let solver = HitoriSolver()
    print("PuzzleForge — sweep-hitori \(size)×\(size), \(count) per fraction\n")
    for fraction in [0.16, 0.20, 0.24, 0.28, 0.32] {
        let gen = HitoriGenerator(size: size, shadedFraction: fraction)
        var unique = 0
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for i in 0..<count {
                var rng = SeededGenerator(seed: 29_000_000 &+ UInt64(i))
                let board = gen.generate(difficulty: .medium, using: &rng)
                if board.size == size, solver.solutionCount(board, limit: 2) == 1 { unique += 1 }
            }
        }
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print(String(format: "  fraction %.2f → unique %2d/%d  (%.2fs, %.0fms/개)",
                     fraction, unique, count, seconds, seconds * 1000 / Double(count)))
    }
    print("\nDone.")
}

func runVerifyHitoriCatalog(path: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let catalog = try? JSONDecoder().decode(StageCatalogFile.self, from: data) else {
        print("못 읽음: \(path)"); return
    }
    let solver = HitoriSolver()
    var nonUnique = 0, sizeMismatch = 0, total = 0
    for chapter in catalog.chapters {
        for stage in chapter.stages {
            total += 1
            guard let board = stage.definition.hitoriBoard() else { continue }
            let expected = StandardContent.hitoriSpec(StageTier(rawValue: stage.definition.difficulty ?? "")!).size
            if board.size != expected { sizeMismatch += 1; print("  ✗ size \(board.size) != \(expected) \(stage.definition.id ?? "")") }
            if !solver.hasUniqueSolution(board) { nonUnique += 1; print("  ✗ non-unique \(stage.definition.id ?? "")") }
        }
    }
    print("\nverify-hitori-catalog: \(total) stages, \(nonUnique) non-unique, \(sizeMismatch) size mismatch")
    print("Done.")
}

// MARK: - Easy as ABC 진단

func runRateEasyAsABC(count: Int) {
    let solver = EasyAsABCSolver()
    let generate = StandardContent.generate(for: .easyAsABC)
    print("PuzzleForge — rate-easyasabc, \(count) per requested tier\n")
    for tier in StageTier.allCases {
        var unique = 0, solvable = 0, totalClues = 0
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for i in 0..<count {
                var rng = SeededGenerator(seed: 13_000_000 &+ UInt64(i))
                let def = generate(tier, &rng)
                guard let board = def.easyAsABCBoard() else { continue }
                let clues = (board.top + board.bottom + board.left + board.right).reduce(0) { $0 + ($1 == nil ? 0 : 1) }
                totalClues += clues
                let solutions = solver.solutionCount(board, limit: 2)
                if solutions >= 1 { solvable += 1 }
                if solutions == 1 { unique += 1 }
            }
        }
        let spec = StandardContent.easyAsABCSpec(tier)
        let avgClues = count > 0 ? Double(totalClues) / Double(count) : 0
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print(String(format: "  %@ %dx%d K%d → unique %d/%d, solvable %d, avg clues %.1f/%d  (%.2fs)",
                     tier.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0),
                     spec.size, spec.size, spec.letters, unique, count, solvable, avgClues, 4 * spec.size, seconds))
    }
    print("\nDone.")
}

func runVerifyEasyAsABCCatalog(path: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let catalog = try? JSONDecoder().decode(StageCatalogFile.self, from: data) else {
        print("못 읽음: \(path)"); return
    }
    let solver = EasyAsABCSolver()
    var nonUnique = 0, mismatch = 0, total = 0
    for chapter in catalog.chapters {
        for stage in chapter.stages {
            total += 1
            guard let board = stage.definition.easyAsABCBoard() else { continue }
            let spec = StandardContent.easyAsABCSpec(StageTier(rawValue: stage.definition.difficulty ?? "")!)
            if board.size != spec.size || board.letters != spec.letters {
                mismatch += 1
                print("  ✗ size/letters \(board.size)/K\(board.letters) != \(spec.size)/K\(spec.letters) \(stage.definition.id ?? "")")
            }
            if !solver.hasUniqueSolution(board) { nonUnique += 1; print("  ✗ non-unique \(stage.definition.id ?? "")") }
        }
    }
    print("\nverify-easyasabc-catalog: \(total) stages, \(nonUnique) non-unique, \(mismatch) size/letters mismatch")
    print("Done.")
}

// MARK: - Star Battle 진단

func runRateStarBattle(count: Int) {
    let solver = StarBattleSolver()
    let generate = StandardContent.generate(for: .starBattle)
    print("PuzzleForge — rate-starbattle, \(count) per requested tier\n")
    for tier in StageTier.allCases {
        var unique = 0
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for i in 0..<count {
                var rng = SeededGenerator(seed: 17_000_000 &+ UInt64(i))
                let def = generate(tier, &rng)
                guard let board = def.starBattleBoard() else { continue }
                if solver.solutionCount(board, limit: 2) == 1 { unique += 1 }
            }
        }
        let spec = StandardContent.starBattleSpec(tier)
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print(String(format: "  %@ %dx%d %d★ → unique %d/%d  (%.2fs, %.1fms/개)",
                     tier.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0),
                     spec.size, spec.size, spec.stars, unique, count, seconds,
                     count > 0 ? seconds * 1000 / Double(count) : 0))
    }
    print("\nDone.")
}

func runVerifyStarBattleCatalog(path: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let catalog = try? JSONDecoder().decode(StageCatalogFile.self, from: data) else {
        print("못 읽음: \(path)"); return
    }
    let solver = StarBattleSolver()
    var nonUnique = 0, mismatch = 0, total = 0
    for chapter in catalog.chapters {
        for stage in chapter.stages {
            total += 1
            guard let board = stage.definition.starBattleBoard() else { continue }
            let spec = StandardContent.starBattleSpec(StageTier(rawValue: stage.definition.difficulty ?? "")!)
            if board.size != spec.size || board.stars != spec.stars {
                mismatch += 1
                print("  ✗ size/stars \(board.size)/\(board.stars)★ != \(spec.size)/\(spec.stars)★ \(stage.definition.id ?? "")")
            }
            if !solver.hasUniqueSolution(board) { nonUnique += 1; print("  ✗ non-unique \(stage.definition.id ?? "")") }
        }
    }
    print("\nverify-starbattle-catalog: \(total) stages, \(nonUnique) non-unique, \(mismatch) size/stars mismatch")
    print("Done.")
}

// MARK: - 누리카베 진단

func runRateNurikabe(count: Int) {
    let solver = NurikabeSolver()
    let generate = StandardContent.generate(for: .nurikabe)
    print("PuzzleForge — rate-nurikabe, \(count) per requested tier\n")
    for tier in StageTier.allCases {
        var unique = 0, solvable = 0
        var totalClues = 0, maxClue = 0
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for i in 0..<count {
                var rng = SeededGenerator(seed: 9_000_000 &+ UInt64(i))
                let def = generate(tier, &rng)
                guard let board = def.nurikabeBoard() else { continue }
                totalClues += board.clues.count
                maxClue = max(maxClue, board.clues.map(\.count).max() ?? 0)
                let solutions = solver.solutionCount(board, limit: 2)
                if solutions >= 1 { solvable += 1 }
                if solutions == 1 { unique += 1 }
            }
        }
        let size = StandardContent.nurikabeSpec(tier).size
        let avgClues = count > 0 ? Double(totalClues) / Double(count) : 0
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print(String(format: "  %@ %dx%d → unique %d/%d, solvable %d, avg clues %.1f, max clue %d  (%.2fs)",
                     tier.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0),
                     size, size, unique, count, solvable, avgClues, maxClue, seconds))
    }
    print("\nDone.")
}

/// 한 보드 크기에서 (바다 비율 × 최대 섬 크기) 격자를 훑어 생성기의 유일해 수율·단서 통계·
/// 시간을 출력한다. `nurikabeSpec` 노브를 정할 때 쓴다 (sweep-hashi와 같은 캘리브레이션 도구).
func runSweepNurikabe(size: Int, count: Int) {
    let solver = NurikabeSolver()
    print("PuzzleForge — sweep-nurikabe \(size)×\(size), \(count) per combo\n")
    for maxIsland in [3, 4, 5] {
        for seaFraction in [0.56, 0.60, 0.64, 0.68] {
            let gen = NurikabeGenerator(size: size, seaFraction: seaFraction, maxIslandSize: maxIsland)
            var unique = 0, totalClues = 0, maxClue = 0
            let clock = ContinuousClock()
            let elapsed = clock.measure {
                for i in 0..<count {
                    var rng = SeededGenerator(seed: 23_000_000 &+ UInt64(i))
                    let board = gen.generate(difficulty: .medium, using: &rng)
                    totalClues += board.clues.count
                    maxClue = max(maxClue, board.clues.map(\.count).max() ?? 0)
                    if solver.solutionCount(board, limit: 2) == 1 { unique += 1 }
                }
            }
            let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
            print(String(format: "  maxIsland %d sea %.2f → unique %2d/%d, avg clues %.1f, max clue %d  (%.2fs, %.0fms/개)",
                         maxIsland, seaFraction, unique, count,
                         Double(totalClues) / Double(count), maxClue, seconds, seconds * 1000 / Double(count)))
        }
        print("")
    }
    print("Done.")
}

func runVerifyNurikabeCatalog(path: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let catalog = try? JSONDecoder().decode(StageCatalogFile.self, from: data) else {
        print("못 읽음: \(path)"); return
    }
    let solver = NurikabeSolver()
    var nonUnique = 0, sizeMismatch = 0, total = 0
    for chapter in catalog.chapters {
        for stage in chapter.stages {
            total += 1
            guard let board = stage.definition.nurikabeBoard() else { continue }
            let expected = StandardContent.nurikabeSpec(StageTier(rawValue: stage.definition.difficulty ?? "")!).size
            if board.size != expected { sizeMismatch += 1; print("  ✗ size \(board.size) != \(expected) \(stage.definition.id ?? "")") }
            if !solver.hasUniqueSolution(board) { nonUnique += 1; print("  ✗ non-unique \(stage.definition.id ?? "")") }
        }
    }
    print("\nverify-nurikabe-catalog: \(total) stages, \(nonUnique) non-unique, \(sizeMismatch) size mismatch")
    print("Done.")
}

// MARK: - 슬리더링크 진단

func runRateSlitherlink(count: Int) {
    let solver = SlitherlinkSolver()
    let generate = StandardContent.generate(for: .slitherlink)
    print("PuzzleForge — rate-slitherlink, \(count) per requested tier\n")
    for tier in StageTier.allCases {
        var unique = 0, solvable = 0, totalClues = 0
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for i in 0..<count {
                var rng = SeededGenerator(seed: 12_000_000 &+ UInt64(i))
                let def = generate(tier, &rng)
                guard let board = def.slitherlinkBoard() else { continue }
                totalClues += board.clues.count
                let solutions = solver.solutionCount(board, limit: 2)
                if solutions >= 1 { solvable += 1 }
                if solutions == 1 { unique += 1 }
            }
        }
        let size = StandardContent.slitherlinkSpec(tier).size
        let avgClues = count > 0 ? Double(totalClues) / Double(count) : 0
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print(String(format: "  %@ %dx%d → unique %d/%d, solvable %d, avg clues %.1f/%d  (%.2fs)",
                     tier.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0),
                     size, size, unique, count, solvable, avgClues, size * size, seconds))
    }
    print("\nDone.")
}

func runVerifySlitherlinkCatalog(path: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let catalog = try? JSONDecoder().decode(StageCatalogFile.self, from: data) else {
        print("못 읽음: \(path)"); return
    }
    let solver = SlitherlinkSolver()
    var nonUnique = 0, sizeMismatch = 0, total = 0
    for chapter in catalog.chapters {
        for stage in chapter.stages {
            total += 1
            guard let board = stage.definition.slitherlinkBoard() else { continue }
            let expected = StandardContent.slitherlinkSpec(StageTier(rawValue: stage.definition.difficulty ?? "")!).size
            if board.size != expected { sizeMismatch += 1; print("  ✗ size \(board.size) != \(expected) \(stage.definition.id ?? "")") }
            if !solver.hasUniqueSolution(board) { nonUnique += 1; print("  ✗ non-unique \(stage.definition.id ?? "")") }
        }
    }
    print("\nverify-slitherlink-catalog: \(total) stages, \(nonUnique) non-unique, \(sizeMismatch) size mismatch")
    print("Done.")
}

/// 보드 한 장을 생성해 단서·유일해를 출력하고, SlitherlinkPuzzles.sample 형식으로 단서를 찍는다.
func runEmitSlitherlink(size: Int, seed: UInt64) {
    var rng = SeededGenerator(seed: seed)
    let board = SlitherlinkGenerator(size: size, clueFloorFraction: 0.5).generate(difficulty: .medium, using: &rng)
    let solver = SlitherlinkSolver()
    let unique = solver.solutionCount(board, limit: 2) == 1
    print("size \(size) seed \(seed) → unique=\(unique), clues=\(board.clues.count)/\(size*size)")
    // 단서 그리드 출력 (빈 칸은 .)
    var grid = [[String]](repeating: [String](repeating: ".", count: size), count: size)
    for clue in board.clues { grid[clue.position.row][clue.position.col] = "\(clue.count)" }
    print("clue grid:")
    for row in grid { print("  " + row.joined(separator: " ")) }
    print("clues (Swift):")
    for clue in board.clues.sorted(by: { $0.position.row != $1.position.row ? $0.position.row < $1.position.row : $0.position.col < $1.position.col }) {
        print("  .init(position: .init(row: \(clue.position.row), col: \(clue.position.col)), count: \(clue.count)),")
    }
    print("Done.")
}

func runVerifyTakuzuCatalog(path: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let catalog = try? JSONDecoder().decode(StageCatalogFile.self, from: data) else {
        print("못 읽음: \(path)"); return
    }
    let rater = TakuzuDifficultyRater()
    let solver = TakuzuSolver()
    var mismatches = 0, nonUnique = 0, total = 0
    for chapter in catalog.chapters {
        for stage in chapter.stages {
            total += 1
            guard let board = stage.definition.takuzuBoard() else { continue }
            let technique = rater.hardestTechniqueRequired(board)
            let givens = (0..<board.size).reduce(0) { sum, r in
                sum + (0..<board.size).reduce(0) { $0 + (board.isGiven(GridPosition(row: r, col: $1)) ? 1 : 0) }
            }
            let measuredTier = technique.flatMap { StandardContent.takuzuTier(size: board.size, givens: givens, technique: $0) }
            let rated = measuredTier?.rawValue ?? "none(\(board.size)×\(board.size)/g\(givens)/\(technique.map { "\($0)" } ?? "?"))"
            let stamped = stage.definition.difficulty ?? "?"
            if !solver.hasUniqueSolution(board) { nonUnique += 1; print("  ✗ non-unique \(stage.definition.id ?? "")") }
            if rated != stamped {
                mismatches += 1
                print("  ✗ \(stage.definition.id ?? "") stamped \(stamped) but rated \(rated)")
            }
        }
    }
    print("\nverify-takuzu-catalog: \(total) stages, \(mismatches) difficulty mismatch, \(nonUnique) non-unique")
    print("Done.")
}

// MARK: - 시카쿠 진단

func runRateShikaku(count: Int) {
    let rater = ShikakuDifficultyRater()
    let solver = ShikakuSolver()
    let generate = StandardContent.generate(for: .shikaku)
    print("PuzzleForge — rate-shikaku, \(count) per requested tier\n")
    for tier in StageTier.allCases {
        var tally = [String: Int]()
        var nonUnique = 0, unitClue = 0
        for i in 0..<count {
            var rng = SeededGenerator(seed: 8_000_000 &+ UInt64(i))
            let def = generate(tier, &rng)
            guard let board = def.shikakuBoard() else { continue }
            if board.clues.contains(where: { $0.area == 1 }) { unitClue += 1 }
            if !solver.hasUniqueSolution(board) { nonUnique += 1 }
            let measured = rater.hardestTechniqueRequired(board)
                .flatMap { StandardContent.shikakuTier(size: board.size, technique: $0) }
            tally[measured?.rawValue ?? "none", default: 0] += 1
        }
        let summary = StageTier.allCases.map { "\($0.rawValue)=\(tally[$0.rawValue] ?? 0)" }
            .joined(separator: " ")
        let extra = "none=\(tally["none"] ?? 0)"
        print("  requested \(tier.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0)) → \(summary) \(extra)  | non-unique \(nonUnique), 1×1 \(unitClue)")
    }
    print("\nDone.")
}

func runVerifyShikakuCatalog(path: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let catalog = try? JSONDecoder().decode(StageCatalogFile.self, from: data) else {
        print("못 읽음: \(path)"); return
    }
    let rater = ShikakuDifficultyRater()
    let solver = ShikakuSolver()
    var mismatches = 0, nonUnique = 0, unitClue = 0, total = 0
    for chapter in catalog.chapters {
        for stage in chapter.stages {
            total += 1
            guard let board = stage.definition.shikakuBoard() else { continue }
            let measured = rater.hardestTechniqueRequired(board)
                .flatMap { StandardContent.shikakuTier(size: board.size, technique: $0) }
            let rated = measured?.rawValue ?? "none(\(board.size)×\(board.size))"
            let stamped = stage.definition.difficulty ?? "?"
            if !solver.hasUniqueSolution(board) { nonUnique += 1; print("  ✗ non-unique \(stage.definition.id ?? "")") }
            if board.clues.contains(where: { $0.area == 1 }) { unitClue += 1; print("  ✗ 1×1 clue \(stage.definition.id ?? "")") }
            if rated != stamped {
                mismatches += 1
                print("  ✗ \(stage.definition.id ?? "") stamped \(stamped) but rated \(rated)")
            }
        }
    }
    print("\nverify-shikaku-catalog: \(total) stages, \(mismatches) tier mismatch, \(nonUnique) non-unique, \(unitClue) with 1×1")
    print("Done.")
}

// MARK: - 하시 진단

/// 한 보드 크기에서 섬 수를 바꿔가며 "측정 기법(degree/connectivity/hypothesis)" 분포와
/// 유일해 비율을 출력한다. 난이도 밴드가 어느 섬 수에 사는지 찾는 용도.
func runSweepHashi(size: Int, count: Int) {
    let rater = HashiDifficultyRater()
    let solver = HashiSolver()
    print("PuzzleForge — sweep-hashi \(size)×\(size), \(count) per island count\n")
    let maxIslands = min(size * size - 2, size * 3)
    for islands in 4...maxIslands {
        let gen = HashiGenerator(size: size, targetIslands: islands)
        var deg = 0, con = 0, hyp = 0, unsolved = 0, nonUnique = 0, actualIslandsSum = 0
        for i in 0..<count {
            var rng = SeededGenerator(seed: 11_000_000 &+ UInt64(i))
            let board = gen.generate(difficulty: .medium, using: &rng)
            actualIslandsSum += board.islands.count
            if !solver.hasUniqueSolution(board) { nonUnique += 1 }
            switch rater.hardestTechniqueRequired(board) {
            case .degree: deg += 1
            case .connectivity: con += 1
            case .hypothesis: hyp += 1
            case nil: unsolved += 1
            }
        }
        let actual = Double(actualIslandsSum) / Double(count)
        print("  islands \(String(format: "%2d", islands)) (actual ~\(String(format: "%.1f", actual))) → degree=\(String(format: "%2d", deg)) conn=\(String(format: "%2d", con)) hyp=\(String(format: "%2d", hyp)) unsolved=\(unsolved) | non-unique \(nonUnique)")
    }
    print("\nDone.")
}

/// 5×5 보드 한 장을 생성해 섬·유일해·측정기법, 그리고 한 해의 다리 배치를 출력한다.
/// 튜토리얼용 손작성 보드를 고를 때 쓴다(해를 알아야 단계 지시를 설계한다).
func runEmitHashi(size: Int, islands: Int, seed: UInt64) {
    var rng = SeededGenerator(seed: seed)
    let board = HashiGenerator(size: size, targetIslands: islands).generate(difficulty: .medium, using: &rng)
    let solver = HashiSolver()
    let rater = HashiDifficultyRater()
    let unique = solver.hasUniqueSolution(board)
    let tech = rater.hardestTechniqueRequired(board)
    print("size \(size) islands \(board.islands.count) seed \(seed) → unique=\(unique), technique=\(tech.map { "\($0)" } ?? "none")")
    print("islands (row,col)=required:")
    for i in board.islands.sorted(by: { $0.position.row != $1.position.row ? $0.position.row < $1.position.row : $0.position.col < $1.position.col }) {
        print("  HashiBoard.Island(position: GridPosition(row: \(i.position.row), col: \(i.position.col)), required: \(i.required)),")
    }
    if let bridges = solveHashiBridges(board) {
        print("solution bridges:")
        for b in bridges {
            print("  (\(b.a.row),\(b.a.col))-(\(b.b.row),\(b.b.col)) ×\(b.count)")
        }
    }
    print("Done.")
}

/// 후보 엣지에 0/1/2를 배정하는 단순 백트래킹으로 한 해의 다리 배치를 복원한다(진단용).
func solveHashiBridges(_ board: HashiBoard) -> [HashiBoard.Bridge]? {
    struct E { let a: GridPosition; let b: GridPosition }
    let islands = board.islands
    var edges = [E]()
    for i in 0..<islands.count {
        for j in (i + 1)..<islands.count {
            let a = islands[i].position, b = islands[j].position
            if a.row == b.row {
                let lo = min(a.col, b.col), hi = max(a.col, b.col)
                if !islands.contains(where: { $0.position.row == a.row && lo < $0.position.col && $0.position.col < hi }) {
                    edges.append(E(a: a, b: b))
                }
            } else if a.col == b.col {
                let lo = min(a.row, b.row), hi = max(a.row, b.row)
                if !islands.contains(where: { $0.position.col == a.col && lo < $0.position.row && $0.position.row < hi }) {
                    edges.append(E(a: a, b: b))
                }
            }
        }
    }
    let required = Dictionary(uniqueKeysWithValues: islands.map { ($0.position, $0.required) })
    var counts = [Int](repeating: 0, count: edges.count)

    func crosses(_ i: Int, _ j: Int) -> Bool {
        let p = edges[i], q = edges[j]
        let pH = p.a.row == p.b.row, qH = q.a.row == q.b.row
        guard pH != qH else { return false }
        let h = pH ? p : q, v = pH ? q : p
        let row = h.a.row, c1 = min(h.a.col, h.b.col), c2 = max(h.a.col, h.b.col)
        let col = v.a.col, r1 = min(v.a.row, v.b.row), r2 = max(v.a.row, v.b.row)
        return c1 < col && col < c2 && r1 < row && row < r2
    }
    func degree(_ pos: GridPosition) -> Int {
        var d = 0
        for (i, e) in edges.enumerated() where e.a == pos || e.b == pos { d += counts[i] }
        return d
    }
    func recurse(_ idx: Int) -> Bool {
        if idx == edges.count {
            for isl in islands where degree(isl.position) != required[isl.position] { return false }
            // 연결성
            var adj = [GridPosition: [GridPosition]]()
            for (i, e) in edges.enumerated() where counts[i] > 0 { adj[e.a, default: []].append(e.b); adj[e.b, default: []].append(e.a) }
            guard let start = islands.first?.position else { return true }
            var seen: Set = [start]; var q = [start]
            while !q.isEmpty { let c = q.removeFirst(); for n in adj[c] ?? [] where seen.insert(n).inserted { q.append(n) } }
            return seen.count == islands.count
        }
        for n in 0...2 {
            if n > 0 {
                var bad = false
                for j in 0..<idx where counts[j] > 0 && crosses(idx, j) { bad = true; break }
                if bad { break }
            }
            counts[idx] = n
            if degree(edges[idx].a) <= required[edges[idx].a]!, degree(edges[idx].b) <= required[edges[idx].b]! {
                if recurse(idx + 1) { return true }
            }
            counts[idx] = 0
        }
        return false
    }
    guard recurse(0) else { return nil }
    var result = [HashiBoard.Bridge]()
    for (i, e) in edges.enumerated() where counts[i] > 0 {
        let (a, b) = e.a.row < e.b.row || (e.a.row == e.b.row && e.a.col < e.b.col) ? (e.a, e.b) : (e.b, e.a)
        result.append(HashiBoard.Bridge(a: a, b: b, count: counts[i]))
    }
    return result
}

func runRateHashi(count: Int) {
    let rater = HashiDifficultyRater()   // QV 참고: 분류 경로엔 안 쓰고 기법 분포만 본다
    let solver = HashiSolver()
    let generate = StandardContent.generate(for: .hashi)
    print("PuzzleForge — rate-hashi, \(count) per requested tier\n")
    for tier in StageTier.allCases {
        var tally = [String: Int]()
        var nonUnique = 0, islandsSum = 0
        var deg = 0, con = 0, hyp = 0, unrated = 0
        for i in 0..<count {
            var rng = SeededGenerator(seed: 9_000_000 &+ UInt64(i))
            let def = generate(tier, &rng)
            guard let board = def.hashiBoard() else { continue }
            islandsSum += board.islands.count
            if !solver.hasUniqueSolution(board) { nonUnique += 1 }
            // 분류는 순수 기하(크기+섬밀도)
            let measured = StandardContent.hashiTier(size: board.size, islands: board.islands.count)
            tally[measured?.rawValue ?? "none", default: 0] += 1
            // 기법 분포는 참고용 QV 지표로만 집계
            switch rater.hardestTechniqueRequired(board) {
            case .degree: deg += 1
            case .connectivity: con += 1
            case .hypothesis: hyp += 1
            case nil: unrated += 1
            }
        }
        let summary = StageTier.allCases.map { "\($0.rawValue)=\(tally[$0.rawValue] ?? 0)" }
            .joined(separator: " ")
        let extra = "none=\(tally["none"] ?? 0)"
        let islandAvg = Double(islandsSum) / Double(count)
        print("  requested \(tier.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0)) → \(summary) \(extra)  | non-unique \(nonUnique), avg islands \(String(format: "%.1f", islandAvg)), tech[deg=\(deg) con=\(con) hyp=\(hyp) unrated=\(unrated)]")
    }
    print("\nDone.")
}

func runVerifyHashiCatalog(path: String) {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let catalog = try? JSONDecoder().decode(StageCatalogFile.self, from: data) else {
        print("못 읽음: \(path)"); return
    }
    let solver = HashiSolver()
    var mismatches = 0, nonUnique = 0, total = 0
    for chapter in catalog.chapters {
        for stage in chapter.stages {
            total += 1
            guard let board = stage.definition.hashiBoard() else { continue }
            let measured = StandardContent.hashiTier(size: board.size, islands: board.islands.count)
            let rated = measured?.rawValue ?? "none(\(board.size)×\(board.size)/i\(board.islands.count))"
            let stamped = stage.definition.difficulty ?? "?"
            if !solver.hasUniqueSolution(board) { nonUnique += 1; print("  ✗ non-unique \(stage.definition.id ?? "")") }
            if rated != stamped {
                mismatches += 1
                print("  ✗ \(stage.definition.id ?? "") stamped \(stamped) but rated \(rated)")
            }
        }
    }
    print("\nverify-hashi-catalog: \(total) stages, \(mismatches) tier mismatch, \(nonUnique) non-unique")
    print("Done.")
}

func runEmitTakuzu(size: Int, difficulty: Difficulty, seed: UInt64) {
    var rng = SeededGenerator(seed: seed)
    let board = TakuzuGenerator(size: size).generate(difficulty: difficulty, using: &rng)
    let rater = TakuzuDifficultyRater()
    let def = PuzzleDefinition.make(from: board)
    var empties = 0
    var lines = [String]()
    for r in 0..<board.size {
        var line = ""
        for c in 0..<board.size {
            let pos = GridPosition(row: r, col: c)
            if board.isGiven(pos) { line += board[pos] == .zero ? "0" : "1" }
            else { line += "."; empties += 1 }
        }
        lines.append(line)
    }
    print("size \(size) requested \(difficulty.rawValue) seed \(seed) → rated \(rater.rate(board)?.rawValue ?? "none"), empties \(empties), hints \(board.constraints.count)")
    print("givens:")
    for l in lines { print("  \"\(l)\",") }
    if !board.constraints.isEmpty {
        print("constraints:")
        for con in board.constraints {
            let k = con.kind == .equal ? "equal" : "different"
            print("  .init(a: GridPosition(row: \(con.a.row), col: \(con.a.col)), b: GridPosition(row: \(con.b.row), col: \(con.b.col)), kind: .\(k)),")
        }
    }
    // 유일해를 복원해 출력 (튜토리얼 보드 만들 때 참고).
    if let s = solveTakuzu(board) {
        print("solution:")
        for row in s { print("  \"\(String(row.map { $0 == 0 ? "0" : "1" }))\",") }
    }
    _ = def
    print("Done.")
}

/// 단순 백트래킹으로 한 해를 채운다 (진단용).
func solveTakuzu(_ board: TakuzuBoard) -> [[Int]]? {
    let engine = TakuzuEngine()
    var b = board
    func firstEmpty() -> GridPosition? {
        for r in 0..<b.size { for c in 0..<b.size where b.cells[r][c] == .empty { return GridPosition(row: r, col: c) } }
        return nil
    }
    func recurse() -> Bool {
        guard engine.conflictPositions(in: b).isEmpty else { return false }
        guard let pos = firstEmpty() else { return engine.isComplete(b) }
        for v in [TakuzuBoard.Cell.zero, .one] {
            b[pos] = v
            if engine.conflictPositions(in: b).isEmpty, recurse() { return true }
        }
        b[pos] = .empty
        return false
    }
    guard recurse() else { return nil }
    return (0..<b.size).map { r in (0..<b.size).map { b.cells[r][$0] == .zero ? 0 : 1 } }
}

func runRateTakuzu(count: Int, size: Int, hints: Int) {
    let gen = TakuzuGenerator(size: size, hintCandidates: hints)
    let rater = TakuzuDifficultyRater()
    print("PuzzleForge — rate-takuzu \(size)×\(size) hints=\(hints), \(count) per requested difficulty\n")
    for target in Difficulty.allCases {
        var tally = ["easy": 0, "medium": 0, "hard": 0, "none": 0]
        var emptiesSum = 0, hintsSum = 0
        for i in 0..<count {
            var rng = SeededGenerator(seed: 7_000_000 &+ UInt64(i))
            let board = gen.generate(difficulty: target, using: &rng)
            let rated = rater.rate(board)
            tally[rated?.rawValue ?? "none", default: 0] += 1
            emptiesSum += board.cells.flatMap { $0 }.count { $0 == .empty }
            hintsSum += board.constraints.count
        }
        let summary = ["easy", "medium", "hard", "none"]
            .map { "\($0)=\(tally[$0]!)" }.joined(separator: " ")
        let givenAvg = Double(size * size) - Double(emptiesSum) / Double(count)
        print("  requested \(target.rawValue.padding(toLength: 6, withPad: " ", startingAt: 0)) → \(summary)  | avg given \(String(format: "%.1f", givenAvg)), avg hints \(String(format: "%.1f", Double(hintsSum)/Double(count)))")
    }
    print("\nDone.")
}

// MARK: - 데일리 날짜별 생성

func runDaily(
    startDate: String, days: Int, outputDir: URL,
    kindCount: Int = 3, kinds: [PuzzleKind]? = nil, tiers: [StageTier] = [.hard, .veryHard]
) {
    guard let start = isoDate(startDate) else {
        print("잘못된 시작 날짜: \(startDate) (yyyy-MM-dd 형식이어야 함)")
        return
    }
    try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

    let builder = DailyBuilder()
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!

    let composition = kinds.map { "kinds=[\($0.map(\.rawValue).joined(separator: ","))]" } ?? "count=\(kindCount)"
    let tierDesc = tiers.map(\.rawValue).joined(separator: ",")
    print("PuzzleForge — generating \(days) daily file(s) from \(startDate) at \(outputDir.path)")
    print("  \(composition), tiers=[\(tierDesc)]\n")
    for offset in 0..<days {
        guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { continue }
        let day = isoString(date)
        let file = builder.build(day: day, kindCount: kindCount, kinds: kinds, tiers: tiers)
        write(file, to: outputDir.appending(path: "\(day).json"))
        let detail = file.puzzles.map { "\($0.kind.rawValue)(\($0.difficulty ?? "?"))" }.joined(separator: ", ")
        print("  \(day): \(detail)")
    }
    print("\nDone.")
}

// MARK: - 인자 파싱 헬퍼

/// `--flag value` 쌍과 위치 인자를 분리한다. (`--flag=value` 도 허용)
func parseFlags(_ args: [String]) -> (positional: [String], flags: [String: String]) {
    var positional = [String]()
    var flags = [String: String]()
    var i = 0
    while i < args.count {
        let arg = args[i]
        if arg.hasPrefix("--") {
            let body = String(arg.dropFirst(2))
            if let eq = body.firstIndex(of: "=") {
                flags[String(body[..<eq])] = String(body[body.index(after: eq)...])
                i += 1
            } else if i + 1 < args.count {
                flags[body] = args[i + 1]
                i += 2
            } else {
                flags[body] = ""
                i += 1
            }
        } else {
            positional.append(arg)
            i += 1
        }
    }
    return (positional, flags)
}

/// StageTier를 대소문자 무시하고 파싱한다 (예: "veryhard" → .veryHard).
func parseTier(_ s: String) -> StageTier? {
    StageTier.allCases.first { $0.rawValue.lowercased() == s.lowercased() }
}

// MARK: - 개별 문제 생성 (emit-one)

/// emit-one <kind> <tier> [count] [outputDir] [seed]
/// 특정 종류·티어의 유일해(+티어) 검증된 문제를 count개 생성해 JSON 배열로 저장한다.
func runEmitOne(args: [String]) {
    let (positional, _) = parseFlags(args)
    guard positional.count >= 2,
          let kind = PuzzleKind(rawValue: positional[0].lowercased()),
          let tier = parseTier(positional[1]) else {
        let kinds = PuzzleKind.allCases.map(\.rawValue).joined(separator: "|")
        let tiers = StageTier.allCases.map(\.rawValue).joined(separator: "|")
        print("사용법: emit-one <kind> <tier> [count] [outputDir] [seed]")
        print("  kind:  \(kinds)")
        print("  tier:  \(tiers) (대소문자 무시)")
        return
    }
    let count = positional.count > 2 ? (Int(positional[2]) ?? 1) : 1
    let outputDir = URL(fileURLWithPath: positional.count > 3 ? positional[3] : "dist/singles", isDirectory: true)
    let baseSeed = positional.count > 4 ? (UInt64(positional[4]) ?? 0) : StandardContent.baseSeed(for: kind) &+ 500_000

    let generate = StandardContent.generate(for: kind)
    let verify = StandardContent.verify(for: kind)
    let rate = StandardContent.rate(for: kind)

    print("PuzzleForge — emit-one \(kind.rawValue) \(tier.rawValue) ×\(count)")

    var results = [PuzzleDefinition]()
    var attempt = baseSeed
    var produced = 0, fails = 0
    while produced < count {
        if fails > 200 * count { print("  ✗ 재시도 한계 초과 — \(produced)/\(count)개만 생성"); break }
        var rng = SeededGenerator(seed: attempt)
        attempt &+= 1_000_003
        var def = generate(tier, &rng)
        guard verify(def), rate == nil || rate!(def) == tier else { fails += 1; continue }
        def.id = "single-\(kind.rawValue)-\(tier.rawValue)-\(produced + 1)"
        def.difficulty = tier.rawValue
        results.append(def)
        produced += 1
    }

    guard !results.isEmpty else { print("Done."); return }
    try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)
    let file = outputDir.appending(path: "\(kind.rawValue)-\(tier.rawValue).json")
    write(results, to: file)
    print("  ✓ \(results.count)개 생성·검증 완료 → \(file.path)")
    print("Done.")
}

func isoToday() -> String { isoString(Date()) }

func isoDate(_ string: String) -> Date? {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.date(from: string)
}

func isoString(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: date)
}

// MARK: - 카탈로그 생성

func runCatalog(outputDir: URL, onlyKind: PuzzleKind?, chapterCount: Int) {
    let builder = CatalogBuilder(chapterCount: chapterCount)  // 챕터당 20스테이지(7/7/6). 튜토리얼은 tutorial-*.json(손작성)
    let dailyPoolCount = 30
    let kinds = onlyKind.map { [$0] } ?? PuzzleKind.allCases

    // 번들에서 디렉토리 구조가 평탄해져도 충돌하지 않도록 고유 파일명을 쓴다.
    try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

    print("PuzzleForge — building catalog (\(chapterCount) chapters) at \(outputDir.path)\n")

    for kind in kinds {
        let generate = StandardContent.generate(for: kind)
        let verify = StandardContent.verify(for: kind)
        let rate = StandardContent.rate(for: kind)  // 측정기가 있으면 스탬프를 정직하게 검증
        let baseSeed = StandardContent.baseSeed(for: kind)

        let catalog = builder.buildCatalog(kind: kind, baseSeed: baseSeed, generate: generate, verify: verify, rate: rate)
        write(catalog, to: outputDir.appending(path: "stages-\(kind.rawValue).json"))
        let stageTotal = catalog.chapters.reduce(0) { $0 + $1.stages.count }

        let pool = builder.buildDailyPool(kind: kind, count: dailyPoolCount, baseSeed: baseSeed, generate: generate, verify: verify, rate: rate)
        write(pool, to: outputDir.appending(path: "daily-\(kind.rawValue).json"))

        print("  \(kind.rawValue): \(catalog.chapters.count) chapters / \(stageTotal) stages, \(pool.puzzles.count) daily")
    }
    print("\nDone.")
}

func write(_ value: some Encodable, to url: URL) {
    guard let data = try? encoder.encode(value) else { return }
    try? data.write(to: url)
}

// MARK: - 간단 요약

func runSummary() {
    let count = arguments.count > 1 ? (Int(arguments[1]) ?? 3) : 3
    let baseSeed = arguments.count > 2 ? (UInt64(arguments[2]) ?? 1) : 1

    print("PuzzleForge — \(count) puzzle(s) per kind/tier, base seed \(baseSeed)\n")
    for tier in StageTier.allCases {
        print("== \(tier.rawValue) ==")
        for i in 0..<count {
            let seed = baseSeed &+ UInt64(i)
            let marks = PuzzleKind.allCases.map { kind -> String in
                var rng = SeededGenerator(seed: seed)
                let def = StandardContent.generate(for: kind)(tier, &rng)
                return "\(kind.rawValue) \(StandardContent.verify(for: kind)(def) ? "✓" : "✗")"
            }
            print("  seed \(seed): \(marks.joined(separator: "  "))")
        }
    }
    print("\nDone.")
}
