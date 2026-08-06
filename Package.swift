// Version: 1.0.0
// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.
import PackageDescription

let package = Package(
	name: "Differator",
	products: [
		.library(name: "Differator", targets: ["Differator"]),
		.executable(name: "dif", targets: ["dif"]),
	],
	targets: [
		.target(
			name: "Differator",
			path: "Sources/Differator"
		),
		.executableTarget(
			name: "dif",
			dependencies: ["Differator"],
			path: "Sources/dif"
		),
		.testTarget(
			name: "DifferatorTests",
			dependencies: ["Differator"],
			path: "Tests/DifferatorTests",
			resources: [.copy("Fixtures")]
		),
	]
)
