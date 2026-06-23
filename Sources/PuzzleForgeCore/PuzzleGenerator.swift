import PuzzleKit

/// 퍼즐 난이도. 지금은 "남은 단서 수"로 거칠게 버킷팅한다 (단서가 적을수록 어렵다).
public enum Difficulty: String, CaseIterable, Sendable {
    case easy
    case medium
    case hard
}

/// 유일해가 보장된 퍼즐을 생성한다.
///
/// 공통 전략(각 구현체): 완성 해를 랜덤 생성 → 단서/칸을 제거하며
/// 솔버로 유일해가 유지되는 동안만 줄인다. 결과는 항상 유일해다.
public protocol PuzzleGenerator {
    associatedtype Board: PuzzleBoard
    func generate(difficulty: Difficulty, using rng: inout SeededGenerator) -> Board
}
