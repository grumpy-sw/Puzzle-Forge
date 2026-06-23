/// 한 퍼즐 종류의 스테이지 카탈로그 (번들 JSON로 직렬화).
///
/// 도구(PuzzleForge)가 생성해 쓰고, 앱이 읽어 챕터/스테이지 목록과
/// 각 스테이지의 퍼즐을 복원한다. 챕터 0은 튜토리얼이다.
public struct StageCatalogFile: Codable, Equatable, Sendable {
    public var kind: PuzzleKind
    public var chapters: [Chapter]

    public init(kind: PuzzleKind, chapters: [Chapter]) {
        self.kind = kind
        self.chapters = chapters
    }

    public struct Chapter: Codable, Equatable, Sendable {
        public var chapter: Int
        public var title: String
        public var stages: [Stage]

        public init(chapter: Int, title: String, stages: [Stage]) {
            self.chapter = chapter
            self.title = title
            self.stages = stages
        }
    }

    public struct Stage: Codable, Equatable, Sendable {
        public var index: Int
        public var definition: PuzzleDefinition

        public init(index: Int, definition: PuzzleDefinition) {
            self.index = index
            self.definition = definition
        }
    }
}

/// 한 퍼즐 종류의 튜토리얼 퍼즐 모음 (손작성, 번들 JSON `tutorial-{kind}.json`).
///
/// 생성기가 만들지 않고 사람이 직접 작성한다. 튜토리얼 문제 수 = `puzzles`의 개수.
/// 단계별 안내 텍스트 같은 교육 메타데이터는 추후 확장한다(지금은 퍼즐 정의만).
public struct TutorialFile: Codable, Equatable, Sendable {
    public var kind: PuzzleKind
    public var puzzles: [PuzzleDefinition]

    public init(kind: PuzzleKind, puzzles: [PuzzleDefinition]) {
        self.kind = kind
        self.puzzles = puzzles
    }
}

/// 데일리 퍼즐 풀. 날짜로 결정적으로 골라 "오늘의 퍼즐"을 정한다.
///
/// 매일 여러 종류의 풀에서 3개를 선택한다 (선택 로직은 앱 측).
public struct DailyPoolFile: Codable, Equatable, Sendable {
    public var kind: PuzzleKind
    public var puzzles: [PuzzleDefinition]

    public init(kind: PuzzleKind, puzzles: [PuzzleDefinition]) {
        self.kind = kind
        self.puzzles = puzzles
    }
}
