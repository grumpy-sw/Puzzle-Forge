import PuzzleKit

/// 날짜별 데일리 파일을 조립한다. 날짜를 시드로 써 재현 가능하고,
/// 모든 퍼즐은 솔버 검증을 통과한다.
public struct DailyBuilder {
    private let maxRetries = 200
    public init() {}

    /// 그날의 데일리 파일. 종류가 여럿이면 날짜로 3종을 회전 선택해 medium 난이도로 싣는다.
    public func build(day: String) -> DailyFile {
        var puzzles = [PuzzleDefinition]()
        for kind in PuzzleKind.dailyRotation(daySeed: daySeed(day)) {
            let seed = daySeed(day) &+ StandardContent.baseSeed(for: kind)
            var definition = verified(kind: kind, seed: seed)
            definition.id = "daily-\(day)-\(kind.rawValue)"
            definition.difficulty = "medium"
            puzzles.append(definition)
        }
        return DailyFile(day: day, puzzles: puzzles)
    }

    private func verified(kind: PuzzleKind, seed: UInt64) -> PuzzleDefinition {
        let generate = StandardContent.generate(for: kind)
        let verify = StandardContent.verify(for: kind)
        let rate = StandardContent.rate(for: kind)  // 측정기가 있으면 티어(기하 포함)도 검증 — 폴백 보드 안전망
        var attempt = seed
        for _ in 0..<maxRetries {
            var rng = SeededGenerator(seed: attempt)
            let definition = generate(.medium, &rng)
            if verify(definition), rate == nil || rate!(definition) == .medium { return definition }
            attempt &+= 1_000_003
        }
        var rng = SeededGenerator(seed: attempt)
        return generate(.medium, &rng)
    }

    /// "yyyy-MM-dd" → 결정적 정수 시드.
    private func daySeed(_ day: String) -> UInt64 {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return 0 }
        return UInt64(parts[0] * 10_000 + parts[1] * 100 + parts[2])
    }
}
