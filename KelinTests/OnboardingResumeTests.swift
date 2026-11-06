import SwiftData
import XCTest
@testable import Kelin

@MainActor
final class OnboardingResumeTests: XCTestCase {
    func testRelaunchWithSpiritEntersHome() async throws {
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let auth = MockAuthService()
        let bootstrap = MockBootstrapService(mode: .newUser)
        let firstLaunch = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap,
            hatchService: MockHatchService()
        )

        try await bootstrapToConversation(firstLaunch)
        XCTAssertEqual(firstLaunch.phase, .ready)

        let relaunch = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: bootstrap,
            hatchService: MockHatchService()
        )

        relaunch.beginLaunch()
        await waitForPhase(.ready, in: relaunch, timeout: .seconds(5))
        XCTAssertEqual(relaunch.phase, .ready)
        XCTAssertNotNil(relaunch.sessionStore.snapshot?.spirit)
    }

    func testCreateSpiritDoesNotRequireFiveRoundComplete() async throws {
        let (appState, _) = try await makeAppStateAtConversation()

        XCTAssertEqual(appState.phase, .ready)
        XCTAssertNil(appState.sessionStore.snapshot?.onboarding.completedAt)
        XCTAssertFalse(appState.isHatching)
        XCTAssertNotEqual(appState.phase, .needsFirstConversation(step: 2))
    }

    func testCreateSpiritDoesNotCallOnboardingComplete() async throws {
        let (appState, _) = try await makeAppStateAtConversation()

        XCTAssertEqual(appState.phase, .ready)
        XCTAssertNil(appState.onboardingCompleteError)
        XCTAssertFalse(EggSelectionOption.variable.subtitle.contains("五"))
    }

    func testRelaunchDoesNotResumeFiveRoundChat() async throws {
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let localStore = LocalStore(modelContainer: container)
        let auth = MockAuthService()

        let firstLaunch = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: MockBootstrapService(mode: .newUser),
            hatchService: MockHatchService()
        )
        try await bootstrapToConversation(firstLaunch)
        XCTAssertEqual(firstLaunch.phase, .ready)
        await firstLaunch.sendOnboardingMessage(content: "未完成句")
        XCTAssertTrue(firstLaunch.onboardingMessages.isEmpty)

        let relaunch = AppState(
            auth: auth,
            localStore: localStore,
            bootstrapService: MockBootstrapService(mode: .newUser),
            hatchService: MockHatchService()
        )
        relaunch.beginLaunch()
        await waitForPhase(.ready, in: relaunch, timeout: .seconds(5))
        await relaunch.sendOnboardingMessage(content: "未完成句")

        XCTAssertTrue(relaunch.onboardingMessages.isEmpty)
        XCTAssertNil(relaunch.onboardingChatError)
        XCTAssertEqual(relaunch.phase, .ready)
    }

    func testHomeEntryDoesNotDependOnOnboardingComplete() async throws {
        let bootstrap = MockBootstrapService(mode: .newUser)
        let (appState, _) = try await makeAppStateAtConversation(bootstrap: bootstrap)

        XCTAssertEqual(appState.phase, .ready)
        await bootstrap.setMode(.fullUser)
        XCTAssertNil(appState.onboardingCompleteError)
        XCTAssertNil(appState.sessionStore.snapshot?.onboarding.completedAt)
    }

    func testChatMapperUsesCloudyWeatherAndSpiritPatch() throws {
        let request = ChatMapper.makeRequest(
            clientMessageID: UUID(uuidString: "00000000-0000-0000-0000-000000000021")!,
            content: "你好",
            context: ChatSendContext.make(weather: "cloudy")
        )
        let body = try APIDecoding.encodeBody(request)
        let json = try XCTUnwrap(String(data: body, encoding: .utf8))
        XCTAssertEqual(request.context.weather, "cloudy")
        XCTAssertEqual(request.source, "text")
        XCTAssertFalse(json.contains("onboarding"))

        let envelope: APIEnvelope<ChatMutationResultDTO> = try APIDecoding.makeJSONDecoder().decode(
            APIEnvelope<ChatMutationResultDTO>.self,
            from: Data(Self.chatSuccessEnvelope.utf8)
        )
        let result = try ChatMapper.mapOnboardingChatResult(try XCTUnwrap(envelope.data))
        XCTAssertEqual(result.completedRounds, 1)
        XCTAssertEqual(result.spirit?.version, 2)
        XCTAssertTrue(result.usesStubProvider)
    }

    func testOnboardingStableIDsCodecRoundTrip() throws {
        let ids = OnboardingStableIDs(
            spiritClientID: UUID(uuidString: "00000000-0000-0000-0000-000000000021")!,
            chatClientMessageID: UUID(uuidString: "00000000-0000-0000-0000-000000000022")!,
            chatContent: "未完成句",
            completeClientID: UUID(uuidString: "00000000-0000-0000-0000-000000000023")!
        )

        let decoded = try OnboardingStableIDsCodec.decode(try OnboardingStableIDsCodec.encode(ids))
        XCTAssertEqual(decoded, ids)
        XCTAssertNotEqual(
            OnboardingConversationDraftID.make(accountUserID: ids.spiritClientID!),
            OnboardingStableIDsDraftID.make(accountUserID: ids.spiritClientID!)
        )
    }

    func testOnboardingConversationCodecRoundTrip() throws {
        let messages = [
            OnboardingMessage(role: .user, text: "你好"),
            OnboardingMessage(role: .spirit, text: "嗯")
        ]

        let data = try OnboardingConversationCodec.encode(messages)
        let decoded = try OnboardingConversationCodec.decode(data)

        XCTAssertEqual(decoded, messages)
    }

    private func makeAppStateAtConversation(
        bootstrap: MockBootstrapService = MockBootstrapService(mode: .newUser)
    ) async throws -> (appState: AppState, complete: MockOnboardingCompleteService) {
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let appState = AppState(
            auth: MockAuthService(),
            localStore: LocalStore(modelContainer: container),
            bootstrapService: bootstrap,
            hatchService: MockHatchService()
        )

        try await bootstrapToConversation(appState)
        return (appState, MockOnboardingCompleteService())
    }

    private func bootstrapToConversation(_ appState: AppState) async throws {
        appState.beginLaunch()
        await waitForPhase(.needsAgreement, in: appState)
        await appState.submitAgreement(
            aiDisclosureAccepted: true,
            hasViewedUserTerms: true,
            hasViewedDataNotice: true
        )
        await appState.createSpirit(selectedOption: .variable)
        XCTAssertEqual(appState.phase, .ready)
    }

    private static let chatSuccessEnvelope = """
    {
      "ok": true,
      "data": {
        "resource": {
          "type": "chat_turn",
          "onboarding": true,
          "generation_source": "stub",
          "user_message": {
            "id": "00000000-0000-0000-0000-000000000031",
            "content": "你好"
          },
          "spirit_message": {
            "id": "00000000-0000-0000-0000-000000000032",
            "content": "嗯。"
          },
          "conversation_window_id": "00000000-0000-0000-0000-000000000041",
          "should_extract": false,
          "usage": { "input_units": 0, "output_units": 0 },
          "speech_audio": null
        },
        "patch": {
          "snapshot_version": 2,
          "spirit": {
            "id": "00000000-0000-0000-0000-000000000101",
            "user_id": "00000000-0000-0000-0000-0000000000A1",
            "name": "未名",
            "egg": "warm",
            "invite_code": "ABCD2345",
            "closeness": 65,
            "curiosity": 55,
            "sharpness": 35,
            "nocturnal": 40,
            "stubborn": 40,
            "hunger": 80,
            "energy": 80,
            "mood": 60,
            "bond": 0,
            "stage": "whelp",
            "status": "home",
            "scholar_marks": [],
            "version": 2,
            "away_until": null,
            "study_until": null,
            "last_interact_at": "2026-09-07T03:46:00Z",
            "created_at": "2026-09-07T03:46:00Z",
            "updated_at": "2026-09-07T03:46:00Z",
            "hatched_at": null
          },
          "room": null,
          "onboarding": {
            "required": true,
            "step": 1,
            "total_steps": 5,
            "completed_at": null
          }
        }
      },
      "error": null,
      "request_id": "req-chat-success",
      "server_time": "2026-09-07T03:46:00Z"
    }
    """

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
}
