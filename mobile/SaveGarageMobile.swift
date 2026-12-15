// SPDX-License-Identifier: GPL-3.0-only
// Unofficial mobile prototype for Save Garage; see root LICENSE and NOTICE.
import SwiftUI
import UniformTypeIdentifiers
import CryptoKit

@main
struct SaveGarageMobile: App {
    var body: some Scene { WindowGroup { BackupView() } }
}

struct BackupView: View {
    @StateObject private var probe = ConsoleProbe()
    @State private var consoleIP = ""
    @State private var importing = false
    @State private var status = "No backup imported."
    @State private var backup: URL?
    var body: some View {
        NavigationStack {
            Form {
                Section("Story mode") {
                    Text("Unofficial prototype. PS5 transfer and editing are not implemented.")
                    Button("Import existing save file") { importing = true }
                    Text(status).font(.footnote).textSelection(.enabled)
                    if let backup { ShareLink(item: backup) { Label("Export backup", systemImage: "square.and.arrow.up") } }
                }
                Section("Console") {
                    TextField("PS5 local IPv4 address", text: $consoleIP).keyboardType(.decimalPad)
                    Button("Check console") { probe.discover(ip: consoleIP) }
                    Button("Cancel check") { probe.cancel() }
                    Text(probe.status)
                    Text("Discovery only. Save transfer unavailable.").font(.footnote)
                }
            }.navigationTitle("SaveGarage Mobile")
            .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
                do {
                    let source = try result.get()
                    let scoped = source.startAccessingSecurityScopedResource()
                    defer { if scoped { source.stopAccessingSecurityScopedResource() } }
                    let values = try source.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
                    guard values.isRegularFile == true, let size = values.fileSize, size > 0, size <= 128 * 1024 * 1024 else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    let data = try Data(contentsOf: source)
                    let root = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
                    let folder = root.appendingPathComponent("Backups", isDirectory: true)
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    let destination = folder.appendingPathComponent(UUID().uuidString + ".save")
                    try data.write(to: destination, options: [.atomic, .completeFileProtection])
                    let verified = try Data(contentsOf: destination)
                    guard SHA256.hash(data: data) == SHA256.hash(data: verified) else {
                        try? FileManager.default.removeItem(at: destination)
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    backup = destination
                    status = "Backup copied and verified. SHA-256: " + SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
                } catch {
                    status = error.localizedDescription
                }
            }
        }
    }
}
