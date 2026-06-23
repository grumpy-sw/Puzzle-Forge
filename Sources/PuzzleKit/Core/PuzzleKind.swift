/// 앱이 지원하는 퍼즐 종류. 새 퍼즐 추가 시 케이스만 늘린다.
///
/// 표시용 문자열(이름·아이콘 등)은 표현 계층이므로 앱 쪽 확장에 둔다 —
/// PuzzleKit은 플랫폼 중립적으로 유지한다.
public enum PuzzleKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case hashi
    case takuzu
    case shikaku
    case nurikabe
    case slitherlink
    case easyAsABC = "easyasabc"
    case starBattle = "starbattle"
    case hitori

    public var id: String { rawValue }

    /// 그날 출제할 퍼즐 종류 (날짜로 결정적 회전). 종류가 `limit` 이하면 전부, 많으면 회전 선택한다.
    /// 데일리 생성(`DailyBuilder`)과 앱 표시가 같은 선택을 쓰도록 한곳에 둔다 — 둘이 어긋나면
    /// 카운트("n/3")가 맞지 않는다. 콘텐츠 풀에 의존하지 않는 순수 함수다(생성기도 호출하므로).
    public static func dailyRotation(daySeed: UInt64, limit: Int = 3) -> [PuzzleKind] {
        let all = allCases
        guard all.count > limit else { return all }
        let start = Int(daySeed % UInt64(all.count))
        return (0..<limit).map { all[(start + $0) % all.count] }
    }
}

/// 오늘 퍼즐 한 판의 진행 상태. 홈 카드 표시에 쓴다.
public enum DailyPuzzleStatus: Equatable, Codable, Sendable {
    case notStarted
    case inProgress
    case completed
}
