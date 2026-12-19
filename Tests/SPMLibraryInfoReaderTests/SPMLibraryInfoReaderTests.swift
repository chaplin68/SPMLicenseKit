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

  /// 1行のリテラル用は改行とタブも書き出す。CRLF は `\u{d}` と `\n` の両方になる
  @Test func singleLineEscapesNewlinesAndTabs() {
    #expect("a \"b\"\r\nc\nd\te".escapedForStringLiteral == #"a \"b\"\u{d}\nc\nd\te"#)
  }

  /// CRLF は Swift では1文字なので、`\r` を書き出して `\n` だけで行が分かれるようにする
  @Test func crlfSplitsIntoIndentedLines() {
    #expect("A\r\n\r\nB\r\n".escapedForMultilineStringLiteral.indent(by: 1) == #"""
        A\u{d}
        \u{d}
        B\u{d}

    """#)
  }

  /// ページ区切りの `\f` などの制御文字はソースに書けないので書き出す。改行とタブはそのまま残す
  @Test func controlCharactersAreEscapedExceptNewlineAndTab() {
    #expect("a\u{c}b\tc\u{0}d\u{7f}".escapedForMultilineStringLiteral == #"a\u{c}b"# + "\t" + #"c\u{0}d\u{7f}"#)
  }
}

@Suite struct ReaderTests {
  /// `workspace-state.json` の隣の `checkouts/<リポジトリ名>/` から LICENSE を読み、中身を変えずに返す。
  /// パスに空白や日本語があっても読める（DerivedData やプロジェクトの置き場所しだいで起きる）
  @Test func readsLicenseFileAsIs() throws {
    let root = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString) 空白 と 日本語")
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

    let libraries = try SPMLibraryInfoReader.parseWorkspaceState(at: statePath.path(percentEncoded: false))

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

  /// 末尾の改行は空行として残り、閉じの `"""` の直前に空の行が1つ入る
  @Test func trailingNewlineIsKept() {
    let code = SPMLicenseCodeGenerator.generate([library(body: "Last line\n")])

    #expect(code.contains("    Last line\n\n    \"\"\""))
  }

  @Test func metadataIsEscapedAndNilURLBecomesNil() {
    let code = SPMLicenseCodeGenerator.generate([
      SPMLibraryInfo(identity: #"id"\x"#, name: "Na\"me\nX\tY", repositoryURL: nil, licenseBody: "body")
    ])

    #expect(code.contains(#"identity: "id\"\\x","#))
    #expect(code.contains(#"name: "Na\"me\nX\tY","#))
    #expect(code.contains("repositoryURL: nil,"))
  }

  @Test func missingLicenseBecomesEmptyBody() {
    let code = SPMLicenseCodeGenerator.generate([library(body: nil)])

    #expect(code.contains("licenseBody: \"\"\"\n\n    \"\"\""))
  }
}
