import Foundation

/// 퍼즐 한 판의 전역 식별자. 저장소의 키로 쓴다.
///
/// - 데일리: `daily-2026-06-13-takuzu` (날짜가 바뀌면 다른 퍼즐)
/// - 레벨:   `level-takuzu-012` (영구 보존)
public struct PuzzleID: RawRepresentable, Hashable, Codable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static func daily(day: String, kind: PuzzleKind) -> PuzzleID {
        PuzzleID(rawValue: "daily-\(day)-\(kind.rawValue)")
    }

    public static func level(kind: PuzzleKind, chapter: Int, index: Int) -> PuzzleID {
        PuzzleID(rawValue: String(format: "level-%@-c%d-%02d", kind.rawValue, chapter, index))
    }

    public var isDaily: Bool {
        rawValue.hasPrefix("daily-")
    }

    public func isDaily(on day: String) -> Bool {
        rawValue.hasPrefix("daily-\(day)-")
    }

    /// 레벨 ID의 챕터 번호. `level-<kind>-c<chapter>-<index>` 형식이 아니면 nil.
    public var levelChapter: Int? {
        guard rawValue.hasPrefix("level-") else { return nil }
        // 마지막 "-c" 토큰에서 챕터 숫자를 읽는다
        let parts = rawValue.split(separator: "-")
        guard let chapterToken = parts.first(where: { $0.hasPrefix("c") }),
              let chapter = Int(chapterToken.dropFirst())
        else { return nil }
        return chapter
    }

    /// 레벨 ID의 스테이지 인덱스 (마지막 토큰). 레벨 형식이 아니면 nil.
    public var levelIndex: Int? {
        guard rawValue.hasPrefix("level-") else { return nil }
        return rawValue.split(separator: "-").last.flatMap { Int($0) }
    }
}
