// swift-tools-version: 6.1
import PackageDescription

let package = Package(
  name: "CryptoService",
  platforms: [.iOS(.v18)],
  products: [
    .library(name: "CryptoService", targets: ["CryptoService"])
  ],
  dependencies: [
    .package(url: "https://github.com/adam-fowler/big-num.git", from: "2.0.2")
  ],
  targets: [
    .target(
      name: "CryptoService",
      dependencies: [
        .product(name: "BigNum", package: "big-num")
      ]
    ),
    .testTarget(
      name: "CryptoServiceTests",
      dependencies: ["CryptoService"]
    ),
  ]
)
