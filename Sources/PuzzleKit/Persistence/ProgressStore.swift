import Foundation

/// 퍼즐 종류를 지운 세션 래퍼. 이종 세션을 한 저장소에 담기 위한 타입.
public enum AnyPuzzleSession: Equatable, Codable, Sendable {
    case takuzu(PuzzleSession<TakuzuBoard>)
    case shikaku(PuzzleSession<ShikakuBoard>)
    case hashi(PuzzleSession<HashiBoard>)
    case nurikabe(PuzzleSession<NurikabeBoard>)
    case slitherlink(PuzzleSession<SlitherlinkBoard>)
    case easyAsABC(PuzzleSession<EasyAsABCBoard>)
    case starBattle(PuzzleSession<StarBattleBoard>)
    case hitori(PuzzleSession<HitoriBoard>)

    public var kind: PuzzleKind {
        switch self {
        case .takuzu: .takuzu
        case .shikaku: .shikaku
        case .hashi: .hashi
        case .nurikabe: .nurikabe
        case .slitherlink: .slitherlink
        case .easyAsABC: .easyAsABC
        case .starBattle: .starBattle
        case .hitori: .hitori
        }
    }

    public var isCompleted: Bool {
        switch self {
        case let .takuzu(session): session.isCompleted
        case let .shikaku(session): session.isCompleted
        case let .hashi(session): session.isCompleted
        case let .nurikabe(session): session.isCompleted
        case let .slitherlink(session): session.isCompleted
        case let .easyAsABC(session): session.isCompleted
        case let .starBattle(session): session.isCompleted
        case let .hitori(session): session.isCompleted
        }
    }

    /// 손댄 흔적(히스토리 또는 완료)이 있는지. 없는 세션은 저장하지 않는다.
    public var hasActivity: Bool {
        switch self {
        case let .takuzu(session): session.canUndo || session.canRedo || session.isCompleted
        case let .shikaku(session): session.canUndo || session.canRedo || session.isCompleted
        case let .hashi(session): session.canUndo || session.canRedo || session.isCompleted
        case let .nurikabe(session): session.canUndo || session.canRedo || session.isCompleted
        case let .slitherlink(session): session.canUndo || session.canRedo || session.isCompleted
        case let .easyAsABC(session): session.canUndo || session.canRedo || session.isCompleted
        case let .starBattle(session): session.canUndo || session.canRedo || session.isCompleted
        case let .hitori(session): session.canUndo || session.canRedo || session.isCompleted
        }
    }

    public var status: DailyPuzzleStatus {
        isCompleted ? .completed : .inProgress
    }
}

/// 퍼즐 ID 기준의 진행 저장소. 데일리와 레벨 모드가 같은 구조를 쓴다.
public struct ProgressStore: Equatable, Codable, Sendable {
    /// PuzzleID.rawValue → 세션
    public var sessions: [String: AnyPuzzleSession]

    public init(sessions: [String: AnyPuzzleSession] = [:]) {
        self.sessions = sessions
    }

    public subscript(id: PuzzleID) -> AnyPuzzleSession? {
        get { sessions[id.rawValue] }
        set { sessions[id.rawValue] = newValue }
    }

    public func status(for id: PuzzleID) -> DailyPuzzleStatus {
        self[id]?.status ?? .notStarted
    }

    /// 오늘이 아닌 데일리 세션을 정리한다. 레벨 세션은 영구 보존.
    public mutating func pruneDailySessions(keeping day: String) {
        sessions = sessions.filter { key, _ in
            let id = PuzzleID(rawValue: key)
            return !id.isDaily || id.isDaily(on: day)
        }
    }

    /// 모든 레벨(스테이지) 진행을 지운다. 데일리 세션은 유지.
    public mutating func clearLevelProgress() {
        sessions = sessions.filter { key, _ in !key.hasPrefix("level-") }
    }
}

/// 연속 일수. 데일리든 레벨이든 하루에 아무 퍼즐 1개만 완료하면 그날이 인정된다.
/// 앱의 목적은 경쟁이 아니라 가벼운 일일 습관이다.
public struct StreakState: Equatable, Codable, Sendable {
    public var count: Int
    public var lastCompletedDay: String?

    public init(count: Int = 0, lastCompletedDay: String? = nil) {
        self.count = count
        self.lastCompletedDay = lastCompletedDay
    }
}
