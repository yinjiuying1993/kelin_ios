import XCTest
@testable import Kelin

final class V3T02Tests: XCTestCase {
    func testAskClosedMapsToAppError() {
        XCTAssertEqual(
            APIErrorMapper.map(
                APIErrorPayload(
                    code: "ASK_CLOSED",
                    message: "request failed",
                    retryable: false,
                    details: nil
                ),
                requestID: "ask-closed"
            ),
            .askClosed
        )
        XCTAssertEqual(
            ErrorCopy.app(.askClosed).message,
            String(localized: "已经评过分，不能再追问。")
        )
    }

    func testInvalidInputMapsCraftFieldKey() {
        XCTAssertEqual(
            APIErrorMapper.map(
                APIErrorPayload(
                    code: "INVALID_INPUT",
                    message: "request failed",
                    retryable: false,
                    details: ["field": "title"]
                ),
                requestID: "invalid-title"
            ),
            .invalidInput(craftFieldKey: "title")
        )
        XCTAssertEqual(
            CraftWriteInvalidField.from(appError: .invalidInput(craftFieldKey: "reference_links")),
            .referenceLinks
        )
        XCTAssertEqual(
            ErrorCopy.app(.invalidInput(craftFieldKey: "detail")).message,
            CraftWriteInvalidField.detail.localizedValidationHint
        )
    }

    func testModerationRejectedStillMaps() {
        XCTAssertEqual(
            APIErrorMapper.map(
                APIErrorPayload(
                    code: "MODERATION_REJECTED",
                    message: "request failed",
                    retryable: false,
                    details: nil
                ),
                requestID: "mod"
            ),
            .moderationRejected
        )
    }

    func testIdempotencyInProgressRetryWithSameClientID() {
        let payload = APIErrorPayload(
            code: "IDEMPOTENCY_IN_PROGRESS",
            message: "busy",
            retryable: true,
            details: nil
        )
        let error = APIErrorMapper.map(payload, requestID: "in-progress")
        XCTAssertEqual(error, .idempotencyInProgress)
        XCTAssertTrue(V3WriteMutationRules.shouldRetryWithSameClientID(error: error, payload: payload))
        XCTAssertFalse(
            V3WriteMutationRules.shouldRetryWithSameClientID(
                error: error,
                payload: APIErrorPayload(
                    code: "IDEMPOTENCY_IN_PROGRESS",
                    message: "busy",
                    retryable: false,
                    details: nil
                )
            )
        )
    }

    func testV3ClientIDStorePersistsPerKey() async throws {
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let store = V3ClientIDStore(localStore: localStore)
        let accountUserID = UUID()

        let createID = try await store.clientID(for: V3ClientIDStore.craftCreateKey, accountUserID: accountUserID)
        let replayID = try await store.clientID(for: V3ClientIDStore.craftCreateKey, accountUserID: accountUserID)
        XCTAssertEqual(createID, replayID)

        let craftID = UUID()
        let patchKey = V3ClientIDStore.craftPatchKey(craftID)
        let patchID = try await store.clientID(for: patchKey, accountUserID: accountUserID)
        XCTAssertNotEqual(patchID, createID)

        try await store.forget(key: V3ClientIDStore.craftCreateKey, accountUserID: accountUserID)
        let newCreateID = try await store.clientID(for: V3ClientIDStore.craftCreateKey, accountUserID: accountUserID)
        XCTAssertNotEqual(newCreateID, createID)
    }
}
