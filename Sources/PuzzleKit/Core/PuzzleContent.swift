/// 디코딩된 전체 퍼즐 콘텐츠(스테이지 카탈로그 + 데일리 풀)에 대한 조회.
/// 번들 로딩(Bundle 의존)은 앱에서, 순수 조회 로직은 여기서.
public struct PuzzleContent: Equatable, Sendable {
    private let stageCatalogs: [PuzzleKind: StageCatalogFile]
    private let dailyPools: [PuzzleKind: DailyPoolFile]
    private let tutorials: [PuzzleKind: TutorialFile]
    /// 스테이지 ID → 정의 (빠른 조회용 인덱스)
    private let stageIndex: [String: PuzzleDefinition]

    public init(
        stageCatalogs: [StageCatalogFile],
        dailyPools: [DailyPoolFile],
        tutorials: [TutorialFile] = []
    ) {
        self.stageCatalogs = Dictionary(uniqueKeysWithValues: stageCatalogs.map { ($0.kind, $0) })
        self.dailyPools = Dictionary(uniqueKeysWithValues: dailyPools.map { ($0.kind, $0) })
        self.tutorials = Dictionary(uniqueKeysWithValues: tutorials.map { ($0.kind, $0) })

        var index = [String: PuzzleDefinition]()
        for catalog in stageCatalogs {
            for chapter in catalog.chapters {
                for stage in chapter.stages {
                    if let id = stage.definition.id { index[id] = stage.definition }
                }
            }
        }
        self.stageIndex = index
    }

    public func chapters(for kind: PuzzleKind) -> [StageCatalogFile.Chapter] {
        stageCatalogs[kind]?.chapters ?? []
    }

    /// 손작성 튜토리얼 퍼즐 목록 (없으면 빈 배열). 개수가 곧 튜토리얼 문제 수다.
    public func tutorialPuzzles(for kind: PuzzleKind) -> [PuzzleDefinition] {
        tutorials[kind]?.puzzles ?? []
    }

    /// 스테이지 ID로 퍼즐 정의를 찾는다.
    public func stageDefinition(for id: PuzzleID) -> PuzzleDefinition? {
        stageIndex[id.rawValue]
    }

    /// 오늘의 데일리 퍼즐. daySeed로 풀에서 결정적으로 고른다.
    public func dailyDefinition(kind: PuzzleKind, daySeed: UInt64) -> PuzzleDefinition? {
        guard let pool = dailyPools[kind], !pool.puzzles.isEmpty else { return nil }
        return pool.puzzles[Int(daySeed % UInt64(pool.puzzles.count))]
    }

    /// 그날 출제할 퍼즐 종류 (최대 3개). 종류가 3개 이하면 전부, 많으면 날짜로 선택.
    public func dailyKinds(daySeed: UInt64, limit: Int = 3) -> [PuzzleKind] {
        let available = PuzzleKind.allCases.filter { dailyPools[$0]?.puzzles.isEmpty == false }
        guard available.count > limit else { return available }
        // 날짜를 시드로 회전 선택 (결정적)
        let start = Int(daySeed % UInt64(available.count))
        return (0..<limit).map { available[(start + $0) % available.count] }
    }
}
