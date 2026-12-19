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
  /// - `\` を先に逃がさないと、文中の `\n` や `\(` がエスケープや埋め込みとして解釈されて文面が変わる
  /// - `\r` は `\r` と書いて残す。CRLF（`\r\n`）は Swift では1文字なので、そのままだと `indent(by:)` の `\n` で行が分かれず、
  ///   2行目以降が字下げされずにコンパイルできない。書いたまま残しても、リテラルの中で `\n` に揃えられて原本と変わる
  var escapedForMultilineStringLiteral: String {
    replacingOccurrences(of: "\\", with: "\\\\")
      .replacingOccurrences(of: "\"", with: "\\\"")
      .replacingOccurrences(of: "\r", with: "\\r")
  }

  /// Swift の1行の文字列リテラル（`"..."`）の中にそのまま書ける形にする。
  /// 複数行用の逃がし方に加えて、改行も `\n` と書き出す（1行のリテラルは改行を含められない）
  var escapedForStringLiteral: String {
    escapedForMultilineStringLiteral.replacingOccurrences(of: "\n", with: "\\n")
  }
}
