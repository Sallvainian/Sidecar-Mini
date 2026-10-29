// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SidecarKit",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [.library(name: "SidecarKit", targets: ["SidecarKit"])],
    targets: [
        .target(name: "SidecarKit"),
        .testTarget(name: "SidecarKitTests", dependencies: ["SidecarKit"]),
    ]
)
