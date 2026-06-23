/// 보드 위의 좌표. 모든 퍼즐이 공유한다.
public struct GridPosition: Hashable, Codable, Sendable {
    public var row: Int
    public var col: Int

    public init(row: Int, col: Int) {
        self.row = row
        self.col = col
    }
}
