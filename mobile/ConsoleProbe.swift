// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import Network
import Combine

// Unicast version of the discovery request in vendor/poc/dt_discovery.py.
// No pairing, authentication, save transfer or console state changes.
@MainActor
final class ConsoleProbe: ObservableObject {
    @Published private(set) var status = "Not connected"
    private var connection: NWConnection?
    private var generation = UUID()

    func cancel() {
        generation = UUID()
        connection?.cancel()
        connection = nil
        status = "Cancelled"
    }

    func discover(ip: String) {
        cancel()
        guard let address = IPv4Address(ip.trimmingCharacters(in: .whitespacesAndNewlines)),
              let first = address.rawValue.first else {
            status = "Enter your PS5 IPv4 address."
            return
        }
        let bytes = Array(address.rawValue)
        guard first == 10 || (first == 172 && (16...31).contains(bytes[1])) ||
              (first == 192 && bytes[1] == 168) else {
            status = "Only private local network addresses are supported."
            return
        }
        let token = UUID()
        generation = token
        let c = NWConnection(host: .ipv4(address), port: 1006, using: .udp)
        connection = c
        status = "Waiting for discovery response…"
        c.stateUpdateHandler = { [weak self, weak c] state in
            Task { @MainActor in
                guard let self, let c, self.generation == token else { return }
                switch state {
                case .ready:
                    let request = Data("SRCH * HTTP/1.1\ndevice-discovery-protocol-version:00030000\n".utf8)
                    c.send(content: request, completion: .contentProcessed { error in
                        if let error {
                            Task { @MainActor in self.finish(token, "Send failed: " + error.localizedDescription) }
                        }
                    })
                    c.receiveMessage { data, _, _, error in
                        Task { @MainActor in
                            if let data, data.count <= 4096,
                               let reply = String(data: data, encoding: .utf8),
                               reply.hasPrefix("HTTP/1.1"),
                               reply.split(whereSeparator: \.isNewline).contains(where: { line in
                                   let fields = line.split(separator: ":", maxSplits: 1)
                                   return fields.count == 2 && fields[0].lowercased() == "host-type" && fields[1].trimmingCharacters(in: .whitespaces).lowercased() == "ps5"
                               }) {
                                self.finish(token, "PS5 discovery response received (not authenticated).")
                            } else {
                                self.finish(token, error?.localizedDescription ?? "Unrecognized discovery response.")
                            }
                        }
                    }
                case .failed(let error): self.finish(token, error.localizedDescription)
                default: break
                }
            }
        }
        c.start(queue: .global(qos: .userInitiated))
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            finish(token, "No PS5 response. Check Wi-Fi, IP address and local network permission.")
        }
    }

    private func finish(_ token: UUID, _ message: String) {
        guard generation == token else { return }
        generation = UUID()
        connection?.cancel()
        connection = nil
        status = message
    }
}
