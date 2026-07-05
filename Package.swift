// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Puzzle-Forge",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "PuzzleKit", targets: ["PuzzleKit"]),
        .library(name: "PuzzleForgeCore", targets: ["PuzzleForgeCore"]),
        .executable(name: "puzzle-forge", targets: ["PuzzleForge"]),
    ],
    targets: [
        // 도메인 + 솔버 + 직렬화 계약. 순수 Foundation(플랫폼 중립).
        .target(
            name: "PuzzleKit",
            exclude: ["Shikaku/README.md"]  // 문서 — 빌드 대상 아님
        ),
        .testTarget(name: "PuzzleKitTests", dependencies: ["PuzzleKit"]),

        // 퍼즐 생성기 로직.
        .target(
            name: "PuzzleForgeCore",
            dependencies: ["PuzzleKit"],
            // 문서 — 빌드 대상 아님
            exclude: [
                "Hashi/README.md",
                "Nurikabe/README.md",
                "Slitherlink/README.md",
                "Hitori/README.md",
            ]
        ),
        .testTarget(name: "PuzzleForgeCoreTests", dependencies: ["PuzzleForgeCore"]),

        // CLI 진입점.
        .executableTarget(name: "PuzzleForge", dependencies: ["PuzzleForgeCore"]),
    ]
)
