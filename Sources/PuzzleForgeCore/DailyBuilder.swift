import PuzzleKit

/// 날짜별 데일리 파일을 조립한다. 날짜를 시드로 써 재현 가능하고,
/// 모든 퍼즐은 솔버 검증(+측정기가 있으면 티어 일치)을 통과한다.
///
/// 세 노브로 그날의 구성을 정한다:
///  - `kindCount`: 하루에 제공할 퍼즐 종 수(기본 3).
///  - `kinds`: 종류를 직접 지정(nil이면 날짜 시드로 `dailyRotation` 회전 선택).
///  - `tiers`: 난이도 티어 풀. **퍼즐마다** 이 풀에서 (날짜·종류 결정적으로) 하나를 무작위로 고른다
///    (기본 `[.hard, .veryHard]`). 풀 원소가 하나면 그 티어로 고정된다.
public struct DailyBuilder {
    private let maxRetries = 200
    public init() {}

    /// 그날의 데일리 파일. 종류·티어 선택은 날짜(+종류)로 결정적이라 같은 입력이면 항상 같은 결과다.
    public func build(
        day: String,
        kindCount: Int = 3,
        kinds: [PuzzleKind]? = nil,
        tiers: [StageTier] = [.hard, .veryHard]
    ) -> DailyFile {
        let seed = daySeed(day)
        let selected = kinds ?? PuzzleKind.dailyRotation(daySeed: seed, limit: kindCount)
        let pool = tiers.isEmpty ? [.hard, .veryHard] : tiers

        var puzzles = [PuzzleDefinition]()
        for kind in selected {
            let tier = pickTier(pool, day: day, kind: kind)
            let genSeed = seed &+ StandardContent.baseSeed(for: kind)
            var definition = verified(kind: kind, tier: tier, seed: genSeed)
            definition.id = "daily-\(day)-\(kind.rawValue)"
            definition.difficulty = tier.rawValue
            puzzles.append(definition)
        }
        return DailyFile(day: day, puzzles: puzzles)
    }

    /// 티어 풀에서 (날짜·종류로 결정적인) 하나를 고른다. 풀이 1개면 그대로.
    private func pickTier(_ pool: [StageTier], day: String, kind: PuzzleKind) -> StageTier {
        guard pool.count > 1 else { return pool[0] }
        var rng = SeededGenerator(seed: daySeed(day) &+ StandardContent.baseSeed(for: kind) &+ 777)
        return pool[Int.random(in: 0..<pool.count, using: &rng)]
    }

    /// 유일해(+측정기가 있으면 요청 티어까지)가 검증될 때까지 시드를 올려 재생성한다.
    private func verified(kind: PuzzleKind, tier: StageTier, seed: UInt64) -> PuzzleDefinition {
        let generate = StandardContent.generate(for: kind)
        let verify = StandardContent.verify(for: kind)
        let rate = StandardContent.rate(for: kind)  // 측정기가 있으면 티어(기하 포함)도 검증
        var attempt = seed
        for _ in 0..<maxRetries {
            var rng = SeededGenerator(seed: attempt)
            let definition = generate(tier, &rng)
            if verify(definition), rate == nil || rate!(definition) == tier { return definition }
            attempt &+= 1_000_003
        }
        var rng = SeededGenerator(seed: attempt)
        return generate(tier, &rng)
    }

    /// "yyyy-MM-dd" → 결정적 정수 시드.
    private func daySeed(_ day: String) -> UInt64 {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return 0 }
        return UInt64(parts[0] * 10_000 + parts[1] * 100 + parts[2])
    }
}
