/// 하루치 데일리 퍼즐 파일. 원격(S3/CDN)·캐시·도구가 공유하는 포맷.
///
/// PuzzleForge가 날짜를 시드로 미리 생성하고, 앱은 오늘 파일을 받아 그대로 보여준다.
/// 그날 제공할 M개 퍼즐을 종류 정보와 함께 싣는다 (앱은 추측하지 않는다).
public struct DailyFile: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    /// "yyyy-MM-dd". 앱은 오늘 날짜와 일치하는지 확인한다.
    public var day: String
    public var puzzles: [PuzzleDefinition]

    public init(
        schemaVersion: Int = DailyFile.currentSchemaVersion,
        day: String,
        puzzles: [PuzzleDefinition]
    ) {
        self.schemaVersion = schemaVersion
        self.day = day
        self.puzzles = puzzles
    }

    /// 종류별 정의 조회. 그날 그 종류가 없으면 nil.
    public func definition(for kind: PuzzleKind) -> PuzzleDefinition? {
        puzzles.first { $0.kind == kind }
    }

    /// 그날 제공되는 퍼즐 종류들.
    public var kinds: [PuzzleKind] {
        puzzles.map(\.kind)
    }
}
