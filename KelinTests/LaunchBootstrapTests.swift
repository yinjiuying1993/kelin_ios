import SwiftData
import XCTest
@testable import Kelin

@MainActor
final class LaunchBootstrapTests: XCTestCase {
    func testLaunchUsesCachedSnapshotBeforeOnlineRefresh() async throws {
        let userID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)

        let cachedSnapshot = try makeFullUserSnapshot(version: 100)
        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: userID,
                payloadData: try BootstrapCacheCodec.encode(cachedSnapshot),
                snapshotVersion: 100,
                updatedAt: cachedSnapshot.serverTime
            )
        )

        let onlineSnapshot = try makeFullUserSnapshot(version: 200)
        let bootstrap = MockBootstrapService(
            mode: .snapshot(onlineSnapshot),
            delay: .milliseconds(150)
        )
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                storedSession: AuthSession(
                    userID: userID,
                    accessToken: "existing-token",
                    expiresAt: Date().addingTimeInterval(3_600)
                )
            )
        )
        let messages = MockMessagesService()
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap,
            messagesService: messages
        )

        appState.beginLaunch()
        await waitUntil({ appState.isShowingCachedSnapshot })

        XCTAssertEqual(appState.sessionStore.snapshot?.snapshotVersion, 100)
        XCTAssertTrue(appState.phase.isLoading)

        await waitUntil({ !appState.isShowingCachedSnapshot }, timeout: .seconds(3))

        XCTAssertEqual(appState.sessionStore.snapshot?.snapshotVersion, 200)
        XCTAssertFalse(appState.isShowingCachedSnapshot)
        XCTAssertFalse(appState.isOffline)
        let messageRequests = await messages.recordedRequests()
        XCTAssertTrue(messageRequests.isEmpty)
    }

    func testBootstrapFailurePreservesCachedSnapshot() async throws {
        let userID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let cachedSnapshot = try makeFullUserSnapshot(version: 120)

        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: userID,
                payloadData: try BootstrapCacheCodec.encode(cachedSnapshot),
                snapshotVersion: 120,
                updatedAt: cachedSnapshot.serverTime
            )
        )

        let bootstrap = MockBootstrapService(mode: .failure(.networkUnavailable))
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                storedSession: AuthSession(
                    userID: userID,
                    accessToken: "existing-token",
                    expiresAt: Date().addingTimeInterval(3_600)
                )
            )
        )
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap
        )

        appState.beginLaunch()
        await waitUntil({ appState.isOffline })

        XCTAssertTrue(appState.isOffline)
        XCTAssertEqual(appState.sessionStore.snapshot?.snapshotVersion, 120)
        XCTAssertEqual(appState.sessionStore.snapshot?.spirit?.name, "雾生")
    }

    func testForeignAccountCacheIsNotLoaded() async throws {
        let accountA = UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!
        let accountB = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)

        let cachedForA = try makeFullUserSnapshot(version: 50, userID: accountA, name: "账号A")
        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: accountA,
                payloadData: try BootstrapCacheCodec.encode(cachedForA),
                snapshotVersion: 50,
                updatedAt: cachedForA.serverTime
            )
        )

        let bootstrap = MockBootstrapService(mode: .newUser)
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                storedSession: AuthSession(
                    userID: accountB,
                    accessToken: "token-b",
                    expiresAt: Date().addingTimeInterval(3_600)
                )
            )
        )
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap
        )

        appState.beginLaunch()
        await waitForPhase(.needsAgreement, in: appState)

        XCTAssertFalse(appState.isShowingCachedSnapshot)
        XCTAssertNil(appState.sessionStore.snapshot?.spirit)
    }

    func testBootstrapCoordinatorSingleFlight() async throws {
        let bootstrap = MockBootstrapService(mode: .fullUser, delay: .milliseconds(100))
        let coordinator = BootstrapCoordinator()

        async let first = coordinator.fetch(using: bootstrap)
        async let second = coordinator.fetch(using: bootstrap)
        _ = try await (first, second)

        let fetchCount = await bootstrap.fetchCountValue()
        XCTAssertEqual(fetchCount, 1)
    }

    func testDiscardLocalCacheReloadsFromBootstrap() async throws {
        let userID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let cachedSnapshot = try makeFullUserSnapshot(version: 120)

        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: userID,
                payloadData: try BootstrapCacheCodec.encode(cachedSnapshot),
                snapshotVersion: 120,
                updatedAt: cachedSnapshot.serverTime
            )
        )

        let bootstrap = MockBootstrapService(mode: .failure(.networkUnavailable))
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                storedSession: AuthSession(
                    userID: userID,
                    accessToken: "existing-token",
                    expiresAt: Date().addingTimeInterval(3_600)
                )
            )
        )
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap
        )

        appState.beginLaunch()
        await waitUntil({ appState.isOffline })
        XCTAssertEqual(appState.phase, .ready)

        await bootstrap.setMode(.newUser)
        await appState.discardLocalCacheAndReload()
        await waitForPhase(.needsAgreement, in: appState)

        XCTAssertNil(appState.sessionStore.snapshot?.spirit)
        XCTAssertFalse(appState.isOffline)
    }

    func testMissingSessionDoesNotShowPreviousAccountRoom() async throws {
        let accountA = UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let cachedForA = try makeFullUserSnapshot(version: 50, userID: accountA, name: "账号A")
        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: accountA,
                payloadData: try BootstrapCacheCodec.encode(cachedForA),
                snapshotVersion: 50,
                updatedAt: cachedForA.serverTime
            )
        )
        let messageA = UUID(uuidString: "00000000-0000-0000-0000-0000000000E1")!
        try await localStore.upsertMessage(
            CachedMessageRecord(
                id: messageA,
                accountUserID: accountA,
                clientID: messageA,
                payloadData: Data("消息A".utf8),
                sendState: .sent,
                createdAt: Date(timeIntervalSince1970: 20)
            )
        )
        try await localStore.upsertDraft(
            DraftRecord(
                id: UUID(uuidString: "00000000-0000-0000-0000-0000000000F1")!,
                accountUserID: accountA,
                kind: .chat,
                payloadData: Data("草稿A".utf8),
                updatedAt: Date(timeIntervalSince1970: 21)
            )
        )

        let sessionStore = SessionStore()
        sessionStore.replace(with: cachedForA)
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                signInDelay: .milliseconds(200)
            )
        )
        let bootstrap = MockBootstrapService(mode: .newUser)
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap,
            sessionStore: sessionStore
        )

        appState.beginLaunch()
        await waitUntil({ appState.phase == .signingInAnonymously })

        XCTAssertNil(appState.sessionStore.snapshot?.spirit)
        XCTAssertNotEqual(appState.sessionStore.snapshot?.spirit?.name, "账号A")

        await waitForPhase(.needsAgreement, in: appState)
        XCTAssertNil(appState.sessionStore.snapshot?.spirit)
        XCTAssertNil(try await localStore.fetchBootstrap(accountUserID: accountA))
        XCTAssertTrue(try await localStore.fetchMessages(accountUserID: accountA).isEmpty)
        XCTAssertTrue(try await localStore.fetchDrafts(accountUserID: accountA).isEmpty)
    }

    func testAccountSwitchDropsPreviousRoomMessagesAndDrafts() async throws {
        let accountA = UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!
        let accountB = UUID(uuidString: "00000000-0000-0000-0000-0000000000B2")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let roomA = try makeFullUserSnapshot(version: 50, userID: accountA, name: "账号A")
        let roomB = try makeFullUserSnapshot(version: 80, userID: accountB, name: "账号B")
        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: accountA,
                payloadData: try BootstrapCacheCodec.encode(roomA),
                snapshotVersion: 50,
                updatedAt: roomA.serverTime
            )
        )
        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: accountB,
                payloadData: try BootstrapCacheCodec.encode(roomB),
                snapshotVersion: 80,
                updatedAt: roomB.serverTime
            )
        )
        let messageA = UUID(uuidString: "00000000-0000-0000-0000-0000000000E1")!
        let messageB = UUID(uuidString: "00000000-0000-0000-0000-0000000000E2")!
        try await localStore.upsertMessage(
            CachedMessageRecord(
                id: messageA,
                accountUserID: accountA,
                clientID: messageA,
                payloadData: Data("消息A".utf8),
                sendState: .sent,
                createdAt: Date(timeIntervalSince1970: 20)
            )
        )
        try await localStore.upsertMessage(
            CachedMessageRecord(
                id: messageB,
                accountUserID: accountB,
                clientID: messageB,
                payloadData: Data("消息B".utf8),
                sendState: .sent,
                createdAt: Date(timeIntervalSince1970: 21)
            )
        )
        try await localStore.upsertDraft(
            DraftRecord(
                id: UUID(uuidString: "00000000-0000-0000-0000-0000000000F1")!,
                accountUserID: accountA,
                kind: .chat,
                payloadData: Data("草稿A".utf8),
                updatedAt: Date(timeIntervalSince1970: 22)
            )
        )
        try await localStore.upsertDraft(
            DraftRecord(
                id: UUID(uuidString: "00000000-0000-0000-0000-0000000000F2")!,
                accountUserID: accountB,
                kind: .chat,
                payloadData: Data("草稿B".utf8),
                updatedAt: Date(timeIntervalSince1970: 23)
            )
        )

        let sessionStore = SessionStore()
        sessionStore.replace(with: roomA)
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                storedSession: AuthSession(
                    userID: accountB,
                    accessToken: "account-b",
                    expiresAt: Date().addingTimeInterval(3_600)
                )
            )
        )
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: MockBootstrapService(mode: .snapshot(roomB)),
            sessionStore: sessionStore
        )

        appState.beginLaunch()
        await waitForPhase(.ready, in: appState)

        XCTAssertEqual(appState.sessionStore.snapshot?.spirit?.name, "账号B")
        XCTAssertNil(try await localStore.fetchBootstrap(accountUserID: accountA))
        XCTAssertTrue(try await localStore.fetchMessages(accountUserID: accountA).isEmpty)
        XCTAssertTrue(try await localStore.fetchDrafts(accountUserID: accountA).isEmpty)
        XCTAssertNotNil(try await localStore.fetchBootstrap(accountUserID: accountB))
        XCTAssertEqual(try await localStore.fetchMessages(accountUserID: accountB).map(\.id), [messageB])
        XCTAssertEqual(try await localStore.fetchDrafts(accountUserID: accountB).count, 1)
    }

    func testAccountDeletionDropsPreviousRoomAndInFlightBootstrap() async throws {
        let userID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let cachedSnapshot = try makeFullUserSnapshot(version: 100, userID: userID, name: "账号A")
        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: userID,
                payloadData: try BootstrapCacheCodec.encode(cachedSnapshot),
                snapshotVersion: 100,
                updatedAt: cachedSnapshot.serverTime
            )
        )

        let bootstrap = MockBootstrapService(
            mode: .snapshot(cachedSnapshot),
            delay: .milliseconds(400)
        )
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                storedSession: AuthSession(
                    userID: userID,
                    accessToken: "existing-token",
                    expiresAt: Date().addingTimeInterval(3_600)
                )
            )
        )
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap
        )

        appState.beginLaunch()
        await waitUntil({ appState.isShowingCachedSnapshot })
        XCTAssertEqual(appState.sessionStore.snapshot?.spirit?.name, "账号A")

        await bootstrap.setMode(.newUser)
        await appState.handleAccountDeleted()

        XCTAssertNil(appState.sessionStore.snapshot?.spirit)
        await waitForPhase(.needsAgreement, in: appState, timeout: .seconds(3))
        XCTAssertNil(appState.sessionStore.snapshot?.spirit)
        XCTAssertNil(try await localStore.fetchBootstrap(accountUserID: userID))
    }

    func testLateBootstrapKeepsTheNewerSnapshot() async throws {
        let userID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let current = try makeFullUserSnapshot(version: 100, userID: userID, name: "账号A")
        let late = try makeFullUserSnapshot(version: 40, userID: userID, name: "迟到")
        try await localStore.upsertBootstrap(
            CachedBootstrapRecord(
                accountUserID: userID,
                payloadData: try BootstrapCacheCodec.encode(current),
                snapshotVersion: 100,
                updatedAt: current.serverTime
            )
        )
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                storedSession: AuthSession(
                    userID: userID,
                    accessToken: "existing-token",
                    expiresAt: Date().addingTimeInterval(3_600)
                )
            )
        )
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: MockBootstrapService(mode: .snapshot(late))
        )

        appState.beginLaunch()
        await waitForPhase(.ready, in: appState)

        XCTAssertEqual(appState.sessionStore.snapshotVersion, 100)
        XCTAssertEqual(appState.sessionStore.snapshot?.spirit?.name, "账号A")
        XCTAssertNotEqual(appState.sessionStore.snapshotVersion, late.snapshotVersion)
    }

    func testStalePatchIsNotMergedAndRefreshesBootstrap() async throws {
        let userID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let current = try makeFullUserSnapshot(version: 100, userID: userID, name: "账号A")
        let refreshed = try makeFullUserSnapshot(version: 200, userID: userID, name: "账号A")
        let bootstrap = MockBootstrapService(mode: .snapshot(current))
        let auth = MockAuthService(
            configuration: MockAuthConfiguration(
                storedSession: AuthSession(
                    userID: userID,
                    accessToken: "existing-token",
                    expiresAt: Date().addingTimeInterval(3_600)
                )
            )
        )
        let appState = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap,
            chatService: StaleRoomChatService(roomText: "被改掉"),
            usesRemoteAPI: true
        )

        appState.beginLaunch()
        await waitForPhase(.ready, in: appState)
        XCTAssertEqual(appState.sessionStore.snapshotVersion, 100)

        await bootstrap.setDelay(.seconds(1))
        await bootstrap.setMode(.snapshot(refreshed))
        let chat = try XCTUnwrap(appState.makeChatViewModel())
        try await chat.submit(text: "你好")
        await waitUntil({
            chat.messages.contains { $0.role == .spirit }
        })

        XCTAssertEqual(appState.sessionStore.snapshotVersion, 100)
        XCTAssertNotEqual(appState.sessionStore.snapshot?.room?.textStatus, "被改掉")
        XCTAssertTrue(appState.sessionStore.needsBootstrapRefresh)

        await waitUntil({ appState.sessionStore.snapshotVersion == 200 }, timeout: .seconds(3))
        XCTAssertEqual(appState.sessionStore.snapshot?.room?.textStatus, current.room?.textStatus)
        XCTAssertNotEqual(appState.sessionStore.snapshot?.room?.textStatus, "被改掉")
        XCTAssertFalse(appState.sessionStore.needsBootstrapRefresh)
        XCTAssertEqual(await bootstrap.fetchCountValue(), 2)
    }

    private func makeFullUserSnapshot(
        version: Int,
        userID: UUID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!,
        name: String = "雾生"
    ) throws -> BootstrapSnapshot {
        let envelope: APIEnvelope<BootstrapDataDTO> = try APIDecoding.makeJSONDecoder().decode(
            APIEnvelope<BootstrapDataDTO>.self,
            from: Data(BootstrapDraftFixtures.fullUserEnvelope.utf8)
        )
        var snapshot = try BootstrapMapper.map(try XCTUnwrap(envelope.data), serverTime: envelope.serverTime)

        guard let baseSpirit = snapshot.spirit else {
            throw AppError.decoding
        }

        let spirit = Spirit(
            id: baseSpirit.id,
            userID: userID,
            name: name,
            egg: baseSpirit.egg,
            inviteCode: baseSpirit.inviteCode,
            stage: baseSpirit.stage,
            status: baseSpirit.status,
            preferences: baseSpirit.preferences,
            awayUntil: baseSpirit.awayUntil,
            studyUntil: baseSpirit.studyUntil,
            lastInteractAt: baseSpirit.lastInteractAt,
            createdAt: baseSpirit.createdAt,
            updatedAt: baseSpirit.updatedAt,
            version: baseSpirit.version
        )

        return BootstrapSnapshot(
            schemaVersion: snapshot.schemaVersion,
            snapshotVersion: version,
            apiVersion: snapshot.apiVersion,
            spirit: spirit,
            room: snapshot.room,
            onboarding: snapshot.onboarding,
            latestMemories: snapshot.latestMemories,
            unreadPostcards: snapshot.unreadPostcards,
            quotas: snapshot.quotas,
            featureFlags: snapshot.featureFlags,
            serverTime: snapshot.serverTime
        )
    }

    private func waitForPhase(
        _ expected: AppPhase,
        in appState: AppState,
        timeout: Duration = .seconds(2)
    ) async {
        let deadline = ContinuousClock.now + timeout

        while ContinuousClock.now < deadline {
            if appState.phase == expected {
                return
            }
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(10))
        }

        XCTFail("Expected phase \(expected), got \(appState.phase)")
    }

    private func waitUntil(
        _ predicate: @escaping @MainActor () -> Bool,
        timeout: Duration = .seconds(2)
    ) async {
        let deadline = ContinuousClock.now + timeout

        while ContinuousClock.now < deadline {
            if predicate() {
                return
            }
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(10))
        }

        XCTFail("Condition not met before timeout")
    }
}

private struct StaleRoomChatService: ChatServiceProtocol {
    let roomText: String

    func sendMessage(
        clientMessageID: UUID,
        content: String,
        context: ChatSendContext,
        source: ChatMessage.Source,
        overlay: ChatSessionOverlay
    ) async throws -> ChatTurnResult {
        _ = overlay
        let now = Date(timeIntervalSince1970: 1_700_500_000)
        return ChatTurnResult(
            userMessage: ChatMessage(
                id: clientMessageID,
                clientID: clientMessageID,
                role: .user,
                content: content,
                source: source,
                status: .accepted,
                createdAt: now
            ),
            spiritMessage: ChatMessage(
                id: UUID(uuidString: "30000000-0000-4000-8000-000000000099")!,
                clientID: UUID(uuidString: "30000000-0000-4000-8000-000000000099")!,
                role: .spirit,
                content: "收到",
                source: .text,
                status: .generated,
                createdAt: now
            ),
            conversationWindowID: UUID(uuidString: "40000000-0000-4000-8000-000000000001")!,
            shouldExtract: false,
            usesStubProvider: true,
            patch: SessionPatch(
                snapshotVersion: 1,
                spirit: nil,
                preferences: nil,
                room: RoomSnapshot(
                    stageImageKey: "formed_image",
                    letterKey: nil,
                    textStatus: roomText,
                    status: .home
                ),
                onboarding: nil,
                serverTime: now
            )
        )
    }
}
