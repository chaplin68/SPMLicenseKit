//
//  String+Extension.swift
//  SPMLicenseInfo
//
//  Created by Kota Endo on 2025/04/13.
//

import Foundation

// 生成処理の内部でだけ使う。パッケージの外へは出さない
extension String {
  /// 各行の先頭に字下げを足す。空行も残す（ライセンス文の段落の区切りを消さない）
  ///
  /// 行は `\n` だけで分ける。CRLF（`\r\n`）は Swift では1文字で分かれないので、先に `escapedForMultilineStringLiteral` で `\r` を書き出してから渡す
  func indent(by level: Int) -> String {
    let indentation = String(repeating: "    ", count: level)
    return split(separator: "\n", omittingEmptySubsequences: false)
      .map { $0.isEmpty ? "" : indentation + $0 }
      .joined(separator: "\n")
  }

  /// Swift の複数行文字列リテラル（`"""`）の中にそのまま書ける形にする。
  ///
  /// - `\` と `"` を逃がす。`\` を逃がさないと、文中の `\n` や `\(` がエスケープや埋め込みとして解釈されて文面が変わる
  /// - 改行とタブ以外の制御文字は `\u{…}` と書き出す。Swift はソース中の制御文字をコンパイルエラーにする（GPL 系の LICENSE はページ区切りに `\f` を使う）。
  ///   `\r` もこの規則で書き出すので、CRLF が `indent(by:)` の `\n` で行に分かれ、リテラルの中で `\n` に揃えられることもない
  var escapedForMultilineStringLiteral: String {
    var escaped = ""
    for scalar in unicodeScalars {
      switch scalar {
      case "\\": escaped += "\\\\"
      case "\"": escaped += "\\\""
      case "\n", "\t": escaped.unicodeScalars.append(scalar)
      case _ where scalar.properties.generalCategory == .control:
        escaped += "\\u{\(String(scalar.value, radix: 16))}"
      default: escaped.unicodeScalars.append(scalar)
      }
    }
    return escaped
  }

  /// Swift の1行の文字列リテラル（`"..."`）の中にそのまま書ける形にする。
  /// 複数行用の逃がし方に加えて、改行とタブも書き出す（1行のリテラルは、複数行と違って生の改行もタブも含められない）
  var escapedForStringLiteral: String {
    escapedForMultilineStringLiteral.unicodeScalars.reduce(into: "") { escaped, scalar in
      switch scalar {
      case "\n": escaped += "\\n"
      case "\t": escaped += "\\t"
      default: escaped.unicodeScalars.append(scalar)
      }
    }
  }
}
