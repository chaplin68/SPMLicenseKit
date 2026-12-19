//
//  plugin.swift
//  SPMLicenseKit
//
//  Created by Kota Endo on 2025/04/12.
//

import PackagePlugin
import Foundation

struct WorkspaceStateNotFoundError: Error & CustomStringConvertible {
    let description: String = "workspace-state.json not found (looked in each parent directory for SourcePackages/workspace-state.json and workspace-state.json)"
}

@main
struct SPMLicensePlugin: BuildToolPlugin {
  /// 依存の状態を記録した `workspace-state.json` を、プラグインの作業ディレクトリから親へたどって探す。
  ///
  /// Xcode は `<DerivedData>/SourcePackages/` に、SwiftPM のコマンドライン（`swift build` / `swift test`）は `.build/` 直下に置く。
  /// コマンドライン側はフォルダ名で絞らない（`--scratch-path` で `.build` 以外の名前にできる）。
  /// どちらも隣に `checkouts/` を持つ。同じ階層では `SourcePackages` を先に見るので、Xcode でのビルドは従来と同じ場所を使う
  ///
  /// - Note: パスは `path(percentEncoded: false)` で取り出す。既定の `path()` は空白や日本語を `%20` などに変え、実在の確認と読み込みに失敗する
  func workspaceState(_ pluginWorkDirectory: URL) throws -> URL {
    var directory = pluginWorkDirectory.absoluteURL

    while directory.pathComponents.count > 1 {
      let xcodeState = directory.appending(path: "SourcePackages").appending(path: "workspace-state.json")
      if FileManager.default.fileExists(atPath: xcodeState.path(percentEncoded: false)) { return xcodeState }

      let commandLineState = directory.appending(path: "workspace-state.json")
      if FileManager.default.fileExists(atPath: commandLineState.path(percentEncoded: false)) { return commandLineState }

      directory.deleteLastPathComponent()
    }
    throw WorkspaceStateNotFoundError()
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
            workspaceStatePath.absoluteURL.path(percentEncoded: false),
            outputFilePath.string
        ],
        environment: [:],
        inputFiles: [Path(workspaceStatePath.path(percentEncoded: false))],
        outputFiles: [outputFilePath]
      )
    ]
  }
}
