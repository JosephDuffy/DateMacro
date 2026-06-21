// swift-tools-version: 6.2

import CompilerPluginSupport
import PackageDescription

let package = Package(
  name: "DateMacro",
  platforms: [
    .macOS(.v10_15),
  ],
  products: [
    .library(
      name: "DateMacro",
      targets: ["DateMacro"]
    ),
    .library(
      name: "DateMacroFoundation",
      targets: ["DateMacroFoundation"]
    ),
  ],
  dependencies: [
    .package(
      url: "https://github.com/swiftlang/swift-syntax",
      "509.1.0"..<"604.0.0"
    ),
    .package(
      url: "https://github.com/pointfreeco/swift-macro-testing",
      from: "0.6.0"
    ),
  ],
  targets: [
    .target(
      name: "DateMacro",
      dependencies: [
        "DateMacroFoundation",
        "DateMacroMacros",
      ]
    ),
    .target(
      name: "DateMacroFoundation"
    ),
    .macro(
      name: "DateMacroMacros",
      dependencies: [
        "DateMacroFoundation",
        .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
        .product(name: "SwiftDiagnostics", package: "swift-syntax"),
        .product(name: "SwiftSyntax", package: "swift-syntax"),
        .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
        .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
      ]
    ),
    .testTarget(
      name: "DateMacroTests",
      dependencies: [
        "DateMacro",
        "DateMacroMacros",
        .product(name: "MacroTesting", package: "swift-macro-testing"),
      ]
    ),
  ]
)
