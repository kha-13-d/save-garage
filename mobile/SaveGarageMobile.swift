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
    @State private var backups: [URL] = []
    var body: some View {
        NavigationStack {
            Form {
                Section("Story mode") {
                    Text("Unofficial prototype. PS5 transfer and editing are not implemented.")
                    Button("Import existing save file") { importing = true }
                    Text(status).font(.footnote).textSelection(.enabled)
                    if let backup { ShareLink(item: backup) { Label("Export latest backup", systemImage: "square.and.arrow.up") } }
                }
                Section("Saved backups") {
                    if backups.isEmpty { Text("No local backups").foregroundStyle(.secondary) }
                    ForEach(backups, id: \.self) { item in
                        ShareLink(item: item) { Text(item.lastPathComponent).font(.caption) }
                    }
                }
                Section("Console") {
                    TextField("PS5 local IPv4 address", text: $consoleIP).keyboardType(.decimalPad)
                    Button("Check console") { probe.discover(ip: consoleIP) }
                    Button("Cancel check") { probe.cancel() }
                    Text(probe.status)
                    Text("Discovery only. Save transfer unavailable.").font(.footnote)
                }
            }.navigationTitle("SaveGarage Mobile")
            .task { refreshBackups() }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
                do {
                    let source = try result.get()
                    let scoped = source.startAccessingSecurityScopedResource()
                    defer { if scoped { source.stopAccessingSecurityScopedResource() } }
                    let values = try source.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
                    guard values.isRegularFile == true, let size = values.fileSize, size > 0, size <= 128 * 1024 * 1024 else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    let handle = try FileHandle(forReadingFrom: source)
                    defer { try? handle.close() }
                    let data = try handle.read(upToCount: 128 * 1024 * 1024 + 1) ?? Data()
                    guard data.count == size, data.count <= 128 * 1024 * 1024 else { throw CocoaError(.fileReadCorruptFile) }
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
                    refreshBackups()
                    status = "Backup copied and verified. SHA-256: " + SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
                } catch {
                    status = error.localizedDescription
                }
            }
        }
    }
    private func refreshBackups() {
        guard let root = try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false) else { return }
        let folder = root.appendingPathComponent("Backups", isDirectory: true)
        backups = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])) ?? []).filter { $0.pathExtension == "save" && (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}
