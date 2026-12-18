//
//  main.swift
//  SPMLicenseKit
//
//  Created by Kota Endo on 2025/04/12.
//

import Foundation
import SPMLibraryInfoReader

// MARK: - 実行コード

guard CommandLine.arguments.count >= 3 else {
    print("Usage: spm-license-generator <workspace-state-json-path> <output-file-path>")
    exit(1)
}

let workspaceStatePath = CommandLine.arguments[1]
let outputFilePath = CommandLine.arguments[2]

do {
    let libraries = try SPMLibraryInfoReader.parseWorkspaceState(at: workspaceStatePath)

    print("Found \(libraries.count) libraries")

    let generatedCode = SPMLicenseCodeGenerator.generate(libraries)

    try generatedCode.write(toFile: outputFilePath, atomically: true, encoding: .utf8)
    print("Successfully generated license info to \(outputFilePath)")
} catch {
    print("Error: \(error)")
    exit(1)
}
