import Foundation
import Testing
@testable import SPMLibraryInfoReader

// 生成されたライセンス文は、原本の LICENSE ファイルと1文字も違わないこと

@Suite struct IndentTests {
  @Test func keepsBlankLines() {
    #expect("A\n\nB".indent(by: 1) == "    A\n\n    B")
  }

  /// 空行に字下げを足すと、行末に空白が残る
  @Test func doesNotIndentBlankLines() {
    #expect("A\n\n\nB\n".indent(by: 1) == "    A\n\n\n    B\n")
  }
}

@Suite struct EscapeTests {
  @Test func escapesBackslashBeforeQuote() {
    #expect(#"say "\n" and \(x)"#.escapedForMultilineStringLiteral == #"say \"\\n\" and \\(x)"#)
  }

  @Test func escapesTripleQuotes() {
    #expect(#"""""#.escapedForMultilineStringLiteral == #"\"\"\""#)
  }
}

@Suite struct ReaderTests {
  /// `workspace-state.json` の隣の `checkouts/<リポジトリ名>/` から LICENSE を読み、中身を変えずに返す
  @Test func readsLicenseFileAsIs() throws {
    let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }

    let checkout = root.appending(path: "checkouts/swift-example")
    try FileManager.default.createDirectory(at: checkout, withIntermediateDirectories: true)
    let license = "MIT License\n\nCopyright (c) 2025 Example\n\n  indented \"quoted\" \\ line\n"
    try license.write(to: checkout.appending(path: "LICENSE.txt"), atomically: true, encoding: .utf8)

    let state = """
    {"object": {"dependencies": [{"packageRef": {
      "identity": "swift-example", "kind": "remoteSourceControl",
      "location": "https://github.com/example/swift-example.git", "name": "SwiftExample"
    }}]}, "version": 7}
    """
    let statePath = root.appending(path: "workspace-state.json")
    try state.write(to: statePath, atomically: true, encoding: .utf8)

    let libraries = try SPMLibraryInfoReader.parseWorkspaceState(at: statePath.path())

    #expect(libraries.count == 1)
    #expect(libraries.first?.name == "SwiftExample")
    #expect(libraries.first?.licenseBody == license)
  }
}

@Suite struct CodeGeneratorTests {
  private func library(body: String?) -> SPMLibraryInfo {
    SPMLibraryInfo(identity: "swift-example", name: "SwiftExample",
                   repositoryURL: "https://github.com/example/swift-example.git", licenseBody: body)
  }

  /// 複数行リテラルの本文は、閉じの `"""` と同じ1段の字下げで始まる。1行目だけ深いと、取り除かれずに空白が残る
  @Test func bodyLinesShareClosingDelimiterIndentation() {
    let code = SPMLicenseCodeGenerator.generate([library(body: "First\n\nSecond")])

    #expect(code.contains("    licenseBody: \"\"\"\n    First\n\n    Second\n    \"\"\"\n"))
  }

  @Test func bodyIsEscaped() {
    let code = SPMLicenseCodeGenerator.generate([library(body: #"a \n "b""#)])

    #expect(code.contains(#"    a \\n \"b\""#))
  }

  @Test func missingLicenseBecomesEmptyBody() {
    let code = SPMLicenseCodeGenerator.generate([library(body: nil)])

    #expect(code.contains("licenseBody: \"\"\"\n\n    \"\"\""))
  }
}
