import Foundation
import Testing
import PuzzleKit

struct PuzzleDefinitionTests {

    private func roundTrip(_ definition: PuzzleDefinition) throws -> PuzzleDefinition {
        let data = try JSONEncoder().encode(definition)
        return try JSONDecoder().decode(PuzzleDefinition.self, from: data)
    }

    // MARK: - 보드 ↔ 정의 ↔ JSON 왕복

    @Test
    func takuzuRoundTripsThroughJSON() throws {
        let board = TakuzuBoard(
            lines: ["0..1", "....", "1..0", "...."],
            constraints: [.init(a: .init(row: 0, col: 0), b: .init(row: 0, col: 1), kind: .equal)]
        )
        let definition = PuzzleDefinition.make(from: board, id: "level-takuzu-c0-01", difficulty: "easy")
        let decoded = try roundTrip(definition)
        #expect(decoded == definition)
        #expect(decoded.takuzuBoard() == board)
    }

    @Test
    func shikakuRoundTripsThroughJSON() throws {
        let board = ShikakuBoard(size: 4, clues: [
            .init(position: .init(row: 0, col: 0), area: 4),
            .init(position: .init(row: 2, col: 0), area: 12),
        ])
        let definition = PuzzleDefinition.make(from: board, id: "level-shikaku-c0-01")
        let decoded = try roundTrip(definition)
        #expect(decoded == definition)
        #expect(decoded.shikakuBoard() == board)
    }

    @Test
    func hashiRoundTripsThroughJSON() throws {
        let board = HashiBoard(size: 5, islands: [
            .init(position: .init(row: 0, col: 0), required: 2),
            .init(position: .init(row: 0, col: 4), required: 2),
        ])
        let definition = PuzzleDefinition.make(from: board, id: "level-hashi-c0-01")
        let decoded = try roundTrip(definition)
        #expect(decoded == definition)
        #expect(decoded.hashiBoard() == board)
    }

    // MARK: - 스키마 잠금 (골든 벡터)

    /// JSON 키와 구조가 의도대로인지 고정한다. 이 스냅샷이 깨지면
    /// 스키마가 바뀐 것이고, 안드로이드 파서/기존 저장본과의 호환을 검토해야 한다.
    @Test
    func takuzuJSONHasNeutralFlatShape() throws {
        let board = TakuzuBoard(
            lines: ["01", "10"],
            constraints: [.init(a: .init(row: 0, col: 0), b: .init(row: 0, col: 1), kind: .different)]
        )
        let definition = PuzzleDefinition.make(from: board, id: "t1", difficulty: "easy")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let json = String(data: try encoder.encode(definition), encoding: .utf8)!

        #expect(json.contains("\"schemaVersion\":1"))
        #expect(json.contains("\"kind\":\"takuzu\""))
        #expect(json.contains("\"givens\":[\"01\",\"10\"]"))
        // 제약은 평탄한 정수 필드로
        #expect(json.contains("\"ar\":0"))
        #expect(json.contains("\"kind\":\"different\""))
    }

    @Test
    func decodesFromHandWrittenJSON() throws {
        // 손으로 쓴(=다른 플랫폼이 만들) JSON도 읽혀야 한다
        let json = """
        {"schemaVersion":1,"kind":"shikaku","payload":{"size":2,"clues":[{"row":0,"col":0,"area":4}]}}
        """
        let definition = try JSONDecoder().decode(PuzzleDefinition.self, from: Data(json.utf8))
        let board = definition.shikakuBoard()
        #expect(board?.size == 2)
        #expect(board?.clues.count == 1)
        // 유일해인지 솔버로 확인 (계약이 실제 풀이 가능 데이터를 싣는지)
        #expect(ShikakuSolver().hasUniqueSolution(board!))
    }

    @Test
    func wrongKindAccessorReturnsNil() {
        let board = TakuzuBoard(lines: ["01", "10"])
        let definition = PuzzleDefinition.make(from: board)
        #expect(definition.shikakuBoard() == nil)
        #expect(definition.hashiBoard() == nil)
        #expect(definition.takuzuBoard() != nil)
    }
}
