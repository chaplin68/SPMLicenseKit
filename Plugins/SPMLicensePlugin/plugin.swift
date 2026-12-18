//
//  plugin.swift
//  SPMLicenseKit
//
//  Created by Kota Endo on 2025/04/12.
//

import PackagePlugin
import Foundation

struct SourcePackagesNotFoundError: Error & CustomStringConvertible {
    let description: String = "SourcePackages not found"
}

@main
struct SPMLicensePlugin: BuildToolPlugin {
  enum SPMLicensePluginError: Swift.Error, CustomStringConvertible {
    case sourcePackagesNotFound

    var description: String {
      switch self {
      case .sourcePackagesNotFound: return "SourcePackages directory not found"
      }
    }
  }

  /// 依存の状態を記録した `workspace-state.json` を、プラグインの作業ディレクトリから親へたどって探す。
  ///
  /// Xcode は `<DerivedData>/SourcePackages/` に、SwiftPM のコマンドライン（`swift build` / `swift test`）は `.build/` 直下に置く。
  /// どちらも隣に `checkouts/` を持つ。同じ階層では `SourcePackages` を先に見るので、Xcode でのビルドは従来と同じ場所を使う
  func workspaceState(_ pluginWorkDirectory: URL) throws -> URL {
    var directory = pluginWorkDirectory.absoluteURL

    while directory.pathComponents.count > 1 {
      let xcodeState = directory.appending(path: "SourcePackages").appending(path: "workspace-state.json")
      if FileManager.default.fileExists(atPath: xcodeState.path()) { return xcodeState }

      let commandLineState = directory.appending(path: "workspace-state.json")
      if FileManager.default.fileExists(atPath: commandLineState.path()) { return commandLineState }

      directory.deleteLastPathComponent()
    }
    throw SourcePackagesNotFoundError()
  }

  func createBuildCommands(context: PluginContext, target: Target) throws -> [Command] {
    let workspaceStatePath = try workspaceState(context.pluginWorkDirectoryURL)
    // 出力ファイルのパス
    let outputFilePath = context.pluginWorkDirectory.appending("SPMLicenseInfo.swift")
    // ビルドコマンドを作成
    return [
      .buildCommand(
        displayName: "Generating SPM License Info",
        executable: try context.tool(named: "spm-license-generator").path,
        arguments: [
            workspaceStatePath.absoluteURL.path(),
            outputFilePath.string
        ],
        environment: [:],
        outputFiles: [outputFilePath]
      )
    ]
  }

  private func findSourcePackages(in directory: Path) throws -> Path {
    var currentDir = directory

    for _ in 0..<10 {
      let sourcePackagesPath = currentDir.appending("SourcePackages")

      if FileManager.default.fileExists(atPath: sourcePackagesPath.string) {
          return sourcePackagesPath
      }

      if currentDir.string == "/" { break }

      // 親ディレクトリに移動
      currentDir = currentDir.removingLastComponent()
    }

    throw SPMLicensePluginError.sourcePackagesNotFound
  }
}
