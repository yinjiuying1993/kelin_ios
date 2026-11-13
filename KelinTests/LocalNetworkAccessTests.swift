import XCTest
@testable import Kelin

final class LocalNetworkAccessTests: XCTestCase {
    func testPrivateLANHostsNeedThePrompt() {
        XCTAssertTrue(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://192.168.100.212:8000")!))
        XCTAssertTrue(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://10.0.0.8")!))
        XCTAssertTrue(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://172.16.0.1")!))
        XCTAssertTrue(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://169.254.1.1")!))
        XCTAssertTrue(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://printer.local")!))
    }

    func testPublicAndLoopbackHostsSkipThePrompt() {
        XCTAssertFalse(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://39.100.116.38:8000")!))
        XCTAssertFalse(LocalNetworkAccess.requiresPrompt(for: URL(string: "https://api.example.com")!))
        XCTAssertFalse(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://127.0.0.1:8000")!))
        XCTAssertFalse(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://localhost:8000")!))
        XCTAssertFalse(LocalNetworkAccess.requiresPrompt(for: URL(string: "http://172.32.0.1")!))
    }
}
