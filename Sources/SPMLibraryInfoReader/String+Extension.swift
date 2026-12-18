//
//  String+Extension.swift
//  SPMLicenseInfo
//
//  Created by Kota Endo on 2025/04/13.
//

public extension String {
  /// 各行の先頭に字下げを足す。空行も残す（ライセンス文の段落の区切りを消さない）
  func indent(by level: Int) -> String {
    let indentation = String(repeating: "    ", count: level)
    return split(separator: "\n", omittingEmptySubsequences: false)
      .map { $0.isEmpty ? "" : indentation + $0 }
      .joined(separator: "\n")
  }

  /// Swift の複数行文字列リテラル（`"""`）の中にそのまま書ける形にする。
  /// `\` を先に逃がさないと、文中の `\n` や `\(` がエスケープや埋め込みとして解釈されて文面が変わる
  var escapedForMultilineStringLiteral: String {
    replacingOccurrences(of: "\\", with: "\\\\")
      .replacingOccurrences(of: "\"", with: "\\\"")
  }
}
