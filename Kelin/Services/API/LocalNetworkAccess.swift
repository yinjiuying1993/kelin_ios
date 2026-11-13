import Foundation
import Network
import UIKit

enum LocalNetworkDecision: Equatable, Sendable {
    /// 不需要本地网络授权，或授权已经允许。启动可以继续发请求。
    case proceed
    /// 用户拒绝了本地网络。
    case denied
}

enum LocalNetworkAccess {
    /// 系统本地网络弹窗还没点时，连接会停在等待。最多等到这里，避免一直停在启动页。
    static let decisionTimeout: Duration = .seconds(90)
    private static let decisionResolvedKey = "kelin.local-network-decision-resolved"

    static var hasResolvedSystemDecision: Bool {
        UserDefaults.standard.bool(forKey: decisionResolvedKey)
    }

    static func markSystemDecisionResolved() {
        UserDefaults.standard.set(true, forKey: decisionResolvedKey)
    }

    static func requiresPrompt(for url: URL) -> Bool {
        guard let host = url.host?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !host.isEmpty
        else {
            return false
        }
        if host == "localhost" || host == "127.0.0.1" || host == "::1" {
            return false
        }
        if host.hasSuffix(".local") {
            return true
        }
        if isPrivateIPv4(host) {
            return true
        }
        return isLocalIPv6(host)
    }

    static func waitForDecision(baseURL: URL) async -> LocalNetworkDecision {
        guard requiresPrompt(for: baseURL), let host = baseURL.host, !host.isEmpty else {
            return .proceed
        }
        let fallbackPort: UInt16 = baseURL.scheme == "https" ? 443 : 80
        let port = UInt16(baseURL.port ?? Int(fallbackPort))
        let probe = LocalNetworkProbe(
            host: host,
            port: port,
            hasResolvedSystemDecision: hasResolvedSystemDecision
        )
        return await withTaskCancellationHandler {
            await probe.wait()
        } onCancel: {
            probe.cancel()
        }
    }

    private static func isPrivateIPv4(_ host: String) -> Bool {
        let parts = host.split(separator: ".")
        guard parts.count == 4 else { return false }
        let octets = parts.compactMap { UInt8($0) }
        guard octets.count == 4 else { return false }
        switch octets[0] {
        case 10:
            return true
        case 169:
            return octets[1] == 254
        case 172:
            return (16...31).contains(octets[1])
        case 192:
            return octets[1] == 168
        default:
            return false
        }
    }

    private static func isLocalIPv6(_ host: String) -> Bool {
        host.hasPrefix("fd") || host.hasPrefix("fc") || host.hasPrefix("fe80")
    }
}

private final class LocalNetworkProbe: @unchecked Sendable {
    private let connection: NWConnection
    private let hasResolvedSystemDecision: Bool
    private let lock = NSLock()
    private var continuation: CheckedContinuation<LocalNetworkDecision, Never>?
    private var didFinish = false
    private var timeout: Task<Void, Never>?
    private var isWaitingForSystemDecision = false
    private var didReturnFromSystemPrompt = false
    private var didBecomeActiveObserver: NSObjectProtocol?

    init(host: String, port: UInt16, hasResolvedSystemDecision: Bool) {
        let endpointPort = NWEndpoint.Port(rawValue: port) ?? 80
        connection = NWConnection(host: NWEndpoint.Host(host), port: endpointPort, using: .tcp)
        self.hasResolvedSystemDecision = hasResolvedSystemDecision
    }

    func wait() async -> LocalNetworkDecision {
        await withCheckedContinuation { continuation in
            lock.lock()
            if didFinish {
                lock.unlock()
                continuation.resume(returning: .proceed)
                return
            }
            self.continuation = continuation
            lock.unlock()

            didBecomeActiveObserver = NotificationCenter.default.addObserver(
                forName: UIApplication.didBecomeActiveNotification,
                object: nil,
                queue: nil
            ) { [weak self] _ in
                self?.applicationDidBecomeActive()
            }
            connection.stateUpdateHandler = { [weak self] state in
                self?.handle(state)
            }
            connection.start(queue: DispatchQueue(label: "kelin.local-network"))
            timeout = Task { [weak self] in
                try? await Task.sleep(for: LocalNetworkAccess.decisionTimeout)
                self?.finish(.proceed)
            }
        }
    }

    func cancel() {
        finish(.proceed)
    }

    private func handle(_ state: NWConnection.State) {
        switch state {
        case .ready:
            LocalNetworkAccess.markSystemDecisionResolved()
            finish(.proceed)
        case .failed(let error):
            if isDenied(error) {
                waitForSystemDecision()
            } else {
                finish(.proceed)
            }
        case .waiting(let error):
            if isDenied(error) {
                waitForSystemDecision()
                return
            }
            if let path = connection.currentPath,
               path.status == .unsatisfied,
               path.unsatisfiedReason != .localNetworkDenied {
                finish(.proceed)
            }
        case .cancelled:
            finish(.proceed)
        case .setup, .preparing:
            break
        @unknown default:
            break
        }
    }

    /// `localNetworkDenied` 也会在系统授权框尚未作答时出现，不能立即当成用户拒绝。
    private func waitForSystemDecision() {
        if hasResolvedSystemDecision {
            finish(.denied)
            return
        }

        lock.lock()
        isWaitingForSystemDecision = true
        let shouldResume = didReturnFromSystemPrompt && !didFinish
        lock.unlock()
        if shouldResume {
            resumeAfterSystemDecision()
        }
    }

    private func applicationDidBecomeActive() {
        lock.lock()
        didReturnFromSystemPrompt = true
        let shouldResume = isWaitingForSystemDecision && !didFinish
        lock.unlock()
        if shouldResume {
            LocalNetworkAccess.markSystemDecisionResolved()
            resumeAfterSystemDecision()
        }
    }

    private func resumeAfterSystemDecision() {
        // 授权框消失后让 Network.framework 先更新路径；真正的请求会验证最终结果。
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.finish(.proceed)
        }
    }

    private func isDenied(_ error: NWError) -> Bool {
        if connection.currentPath?.unsatisfiedReason == .localNetworkDenied {
            return true
        }
        if case .posix(let code) = error, code == .EPERM {
            return true
        }
        if case .dns(let code) = error, code == -65570 {
            return true
        }
        return false
    }

    private func finish(_ decision: LocalNetworkDecision) {
        lock.lock()
        if didFinish {
            lock.unlock()
            return
        }
        didFinish = true
        let continuation = continuation
        self.continuation = nil
        let timeout = timeout
        self.timeout = nil
        let observer = didBecomeActiveObserver
        didBecomeActiveObserver = nil
        lock.unlock()
        timeout?.cancel()
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        connection.cancel()
        continuation?.resume(returning: decision)
    }
}
