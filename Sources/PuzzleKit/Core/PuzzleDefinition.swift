import Foundation

/// 데일리·레벨이 공유하는 퍼즐 직렬화 포맷이자 크로스플랫폼 계약.
///
/// payload는 종류별 평탄한 구조로 인코딩한다 — Swift enum의 기본 Codable 형태를
/// 피해 kotlinx.serialization 등 다른 플랫폼에서도 자연스럽게 읽히도록 한다.
public struct PuzzleDefinition: Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var id: String?
    public var kind: PuzzleKind
    public var difficulty: String?
    public var payload: Payload

    public init(
        schemaVersion: Int = PuzzleDefinition.currentSchemaVersion,
        id: String? = nil,
        kind: PuzzleKind,
        difficulty: String? = nil,
        payload: Payload
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.kind = kind
        self.difficulty = difficulty
        self.payload = payload
    }

    public enum Payload: Equatable, Sendable {
        case takuzu(Takuzu)
        case shikaku(Shikaku)
        case hashi(Hashi)
        case nurikabe(Nurikabe)
        case slitherlink(Slitherlink)
        case easyAsABC(EasyAsABC)
        case starBattle(StarBattle)
        case hitori(Hitori)
    }

    public struct Takuzu: Codable, Equatable, Sendable {
        public var size: Int
        /// 각 행 문자열. '0'/'1'은 주어진 칸, '.'은 빈 칸.
        public var givens: [String]
        public var constraints: [Constraint]

        public struct Constraint: Codable, Equatable, Sendable {
            public var ar: Int, ac: Int, br: Int, bc: Int
            public var kind: String  // "equal" | "different"
        }
    }

    public struct Shikaku: Codable, Equatable, Sendable {
        public var size: Int
        public var clues: [Clue]
        public struct Clue: Codable, Equatable, Sendable {
            public var row: Int, col: Int, area: Int
        }
    }

    public struct Hashi: Codable, Equatable, Sendable {
        public var size: Int
        public var islands: [Island]
        public struct Island: Codable, Equatable, Sendable {
            public var row: Int, col: Int, required: Int
        }
    }

    public struct Nurikabe: Codable, Equatable, Sendable {
        public var size: Int
        public var clues: [Clue]
        public struct Clue: Codable, Equatable, Sendable {
            public var row: Int, col: Int, count: Int
        }
    }

    public struct Slitherlink: Codable, Equatable, Sendable {
        public var size: Int
        public var clues: [Clue]
        public struct Clue: Codable, Equatable, Sendable {
            public var row: Int, col: Int, count: Int
        }
    }

    /// Easy as ABC. 가장자리 단서만 싣는다(내부 given 없음). 각 변 배열은 길이 size,
    /// 값은 글자 인덱스(0‥letters−1), `null`은 단서 없음. 다른 플랫폼에서도 JSON
    /// 배열의 null로 자연스럽게 읽힌다.
    public struct EasyAsABC: Codable, Equatable, Sendable {
        public var size: Int
        public var letters: Int
        public var top: [Int?]
        public var bottom: [Int?]
        public var left: [Int?]
        public var right: [Int?]
    }

    /// Star Battle. 영역 분할(`regions`)과 줄/영역당 별 수(`stars`)만 싣는다 — 미리 놓인 별은 없다.
    /// `regions`는 행 단위 2차원 배열(값은 영역 id 0‥size−1)이라 다른 플랫폼에서도 자연스럽게 읽힌다.
    public struct StarBattle: Codable, Equatable, Sendable {
        public var size: Int
        public var stars: Int
        public var regions: [[Int]]
    }

    /// Hitori. 숫자 격자(`numbers`)만 싣는다 — 칠하기는 플레이어 입력이므로 보드는 빈 상태로
    /// 복원한다. `numbers`는 행 단위 2차원 배열이라 다른 플랫폼에서도 자연스럽게 읽힌다.
    public struct Hitori: Codable, Equatable, Sendable {
        public var size: Int
        public var numbers: [[Int]]
    }
}

// MARK: - Codable (payload를 kind에 따라 평탄하게)

extension PuzzleDefinition: Codable {
    enum CodingKeys: String, CodingKey {
        case schemaVersion, id, kind, difficulty, payload
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        kind = try container.decode(PuzzleKind.self, forKey: .kind)
        difficulty = try container.decodeIfPresent(String.self, forKey: .difficulty)
        switch kind {
        case .takuzu: payload = .takuzu(try container.decode(Takuzu.self, forKey: .payload))
        case .shikaku: payload = .shikaku(try container.decode(Shikaku.self, forKey: .payload))
        case .hashi: payload = .hashi(try container.decode(Hashi.self, forKey: .payload))
        case .nurikabe: payload = .nurikabe(try container.decode(Nurikabe.self, forKey: .payload))
        case .slitherlink: payload = .slitherlink(try container.decode(Slitherlink.self, forKey: .payload))
        case .easyAsABC: payload = .easyAsABC(try container.decode(EasyAsABC.self, forKey: .payload))
        case .starBattle: payload = .starBattle(try container.decode(StarBattle.self, forKey: .payload))
        case .hitori: payload = .hitori(try container.decode(Hitori.self, forKey: .payload))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encodeIfPresent(id, forKey: .id)
        try container.encode(kind, forKey: .kind)
        try container.encodeIfPresent(difficulty, forKey: .difficulty)
        switch payload {
        case let .takuzu(p): try container.encode(p, forKey: .payload)
        case let .shikaku(p): try container.encode(p, forKey: .payload)
        case let .hashi(p): try container.encode(p, forKey: .payload)
        case let .nurikabe(p): try container.encode(p, forKey: .payload)
        case let .slitherlink(p): try container.encode(p, forKey: .payload)
        case let .easyAsABC(p): try container.encode(p, forKey: .payload)
        case let .starBattle(p): try container.encode(p, forKey: .payload)
        case let .hitori(p): try container.encode(p, forKey: .payload)
        }
    }
}
