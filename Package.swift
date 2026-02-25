// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "IMGToolX",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "IMGToolX", targets: ["IMGToolX"])
    ],
    dependencies: [
        .package(url: "https://github.com/SDWebImage/SDWebImage.git", from: "5.19.0"),
        .package(url: "https://github.com/SDWebImage/SDWebImageSwiftUI.git", from: "3.0.0")
    ],
    targets: [
        .executableTarget(
            name: "IMGToolX",
            dependencies: [
                "SDWebImage",
                .product(name: "SDWebImageSwiftUI", package: "SDWebImageSwiftUI")
            ],
            path: "Sources/IMGToolX"
        )
    ]
)
