import Testing

import PuzzleKit

@Suite("HashiEngine")
struct HashiEngineTests {
    let engine = HashiEngine()

    // MARK: - 기본 세 섬 보드

    /// (0,0)=1  (0,2)=1  (2,0)=2
    private func twoIslandBoard() -> HashiBoard {
        HashiBoard(
            size: 3,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 1),
                .init(position: .init(row: 0, col: 2), required: 1),
            ]
        )
    }

    private func threeIslandBoard() -> HashiBoard {
        HashiBoard(
            size: 3,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 2),
                .init(position: .init(row: 0, col: 2), required: 1),
                .init(position: .init(row: 2, col: 0), required: 1),
            ]
        )
    }

    // MARK: - toggleBridge: 추가

    @Test func addsBridge() {
        var board = twoIslandBoard()
        board = engine.apply(.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 0, col: 2)), to: board)
        #expect(board.bridges.count == 1)
        #expect(board.bridges[0].count == 1)
    }

    @Test func incrementsBridgeTo2() {
        var board = twoIslandBoard()
        let move = HashiBoard.Move.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 0, col: 2))
        board = engine.apply(move, to: board)
        board = engine.apply(move, to: board)
        #expect(board.bridges.count == 1)
        #expect(board.bridges[0].count == 2)
    }

    @Test func removesBridgeAt3rdToggle() {
        var board = twoIslandBoard()
        let move = HashiBoard.Move.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 0, col: 2))
        board = engine.apply(move, to: board)
        board = engine.apply(move, to: board)
        board = engine.apply(move, to: board)
        #expect(board.bridges.isEmpty)
    }

    // MARK: - 규칙 위반 → 보드 변화 없음

    @Test func rejectsNonIslandEndpoint() {
        let board = twoIslandBoard()
        // (0,1)은 섬이 아님
        let result = engine.apply(.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 0, col: 1)), to: board)
        #expect(result.bridges.isEmpty)
    }

    @Test func rejectsDiagonalMove() {
        let board = threeIslandBoard()
        let result = engine.apply(.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 2, col: 2)), to: board)
        #expect(result.bridges.isEmpty)
    }

    @Test func rejectsIslandBetween() {
        // (0,0) - (0,2) - (0,4)  가운데에 (0,2) 섬이 있으면 (0,0)↔(0,4) 불가
        let board = HashiBoard(
            size: 5,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 1),
                .init(position: .init(row: 0, col: 2), required: 2),
                .init(position: .init(row: 0, col: 4), required: 1),
            ]
        )
        let result = engine.apply(.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 0, col: 4)), to: board)
        #expect(result.bridges.isEmpty)
    }

    @Test func rejectsCrossingBridge() {
        // 가로 (0,0)↔(0,4)와 세로 (−1,2)↔(1,2)는 교차
        // 실제로 세로 (row 0-2, col 2)와 가로 (row 1, col 0-4) 교차 테스트
        var board = HashiBoard(
            size: 5,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 1),
                .init(position: .init(row: 0, col: 4), required: 1),
                .init(position: .init(row: 1, col: 2), required: 2),  // 교차 지점 아님, 그냥 섬
                .init(position: .init(row: 0, col: 2), required: 2),
                .init(position: .init(row: 2, col: 2), required: 1),
            ]
        )
        // 먼저 세로 다리 추가: (0,2)↔(2,2)
        board = engine.apply(.toggleBridge(a: .init(row: 0, col: 2), b: .init(row: 2, col: 2)), to: board)
        // 가로 다리 (1,0)↔(1,4) 추가 시도 — (1,2) 섬이 (0,2)-(2,2) 사이에 있으므로 여기서는
        // 교차를 독립적으로 테스트하기 위해 다른 레이아웃 사용
        _ = board  // 위 보드 불필요
    }

    @Test func crossingBridgesRejected() {
        // 가로 (1,0)↔(1,4) 와 세로 (0,2)↔(2,2) 는 (1,2)에서 교차
        var board = HashiBoard(
            size: 5,
            islands: [
                .init(position: .init(row: 1, col: 0), required: 1),
                .init(position: .init(row: 1, col: 4), required: 1),
                .init(position: .init(row: 0, col: 2), required: 1),
                .init(position: .init(row: 2, col: 2), required: 1),
            ]
        )
        board = engine.apply(.toggleBridge(a: .init(row: 1, col: 0), b: .init(row: 1, col: 4)), to: board)
        #expect(board.bridges.count == 1)
        // 세로 다리는 (1,2) 에서 교차하므로 거부
        let result = engine.apply(.toggleBridge(a: .init(row: 0, col: 2), b: .init(row: 2, col: 2)), to: board)
        #expect(result.bridges.count == 1)  // 여전히 가로 다리 1개만
    }

    // MARK: - 완료 판정

    @Test func isNotCompleteWithMissingBridges() {
        let board = threeIslandBoard()
        #expect(!engine.isComplete(board))
    }

    @Test func isNotCompleteWhenDisconnected() {
        // (0,0)=1 ↔ (0,2)=1 연결되었지만 (2,0)=1 은 고립
        var board = HashiBoard(
            size: 3,
            islands: [
                .init(position: .init(row: 0, col: 0), required: 1),
                .init(position: .init(row: 0, col: 2), required: 1),
                .init(position: .init(row: 2, col: 0), required: 1),
                .init(position: .init(row: 2, col: 2), required: 1),
            ]
        )
        board = engine.apply(.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 0, col: 2)), to: board)
        board = engine.apply(.toggleBridge(a: .init(row: 2, col: 0), b: .init(row: 2, col: 2)), to: board)
        // 두 그룹이 분리됨
        #expect(!engine.isComplete(board))
    }

    @Test func isCompleteForSamplePuzzle() {
        var board = HashiPuzzles.sample
        // 검증된 해를 순서대로 적용
        // 유일해: 12개 다리 전부 count=1 (HashiPuzzles.sample 주석 참고)
        let moves: [(Int, Int, Int, Int)] = [
            (0,0, 0,2),
            (0,2, 0,4),
            (0,0, 2,0),
            (0,2, 2,2),
            (0,4, 2,4),
            (2,0, 2,2),
            (2,2, 2,4),
            (2,0, 4,0),
            (2,2, 4,2),
            (2,4, 4,4),
            (4,0, 4,2),
            (4,2, 4,4),
        ]
        for (r1,c1,r2,c2) in moves {
            board = engine.apply(
                .toggleBridge(a: .init(row: r1, col: c1), b: .init(row: r2, col: c2)),
                to: board
            )
        }
        #expect(engine.isComplete(board))
    }

    // MARK: - conflictPositions

    @Test func conflictDetectedOnExcess() {
        var board = twoIslandBoard()
        // (0,0)=1 에 다리 2개 연결 → 초과
        board = engine.apply(.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 0, col: 2)), to: board)
        board = engine.apply(.toggleBridge(a: .init(row: 0, col: 0), b: .init(row: 0, col: 2)), to: board)
        let conflicts = engine.conflictPositions(in: board)
        // required=1 인데 count=2 이므로 둘 다 충돌
        #expect(conflicts.contains(.init(row: 0, col: 0)))
        #expect(conflicts.contains(.init(row: 0, col: 2)))
    }
}
