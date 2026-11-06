import SwiftData
import XCTest
@testable import Kelin

@MainActor
final class OnboardingConversationTests: XCTestCase {
    func testCreateSpiritEntersHomeWithoutFiveRounds() async throws {
        let (appState, _) = try await makeAppStateAtConversation()

        XCTAssertEqual(appState.phase, .ready)
        XCTAssertEqual(appState.sessionStore.snapshot?.onboarding.step, 0)
        XCTAssertNil(appState.sessionStore.snapshot?.onboarding.completedAt)
        XCTAssertTrue(appState.onboardingMessages.isEmpty)

        await appState.sendOnboardingMessage(content: "这句不应挡住首页")

        XCTAssertEqual(appState.phase, .ready)
        XCTAssertTrue(appState.onboardingMessages.isEmpty)
        XCTAssertFalse(EggSelectionOption.variable.subtitle.contains("五"))
    }

    private func makeAppStateAtConversation() async throws -> (appState: AppState, chat: MockOnboardingChatService) {
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let appState = AppState(
            auth: MockAuthService(),
            localStore: LocalStore(modelContainer: container),
            bootstrapService: MockBootstrapService(mode: .newUser),
            hatchService: MockHatchService()
        )

        appState.beginLaunch()
        await waitForPhase(.needsAgreement, in: appState)
        await appState.submitAgreement(
            aiDisclosureAccepted: true,
            hasViewedUserTerms: true,
            hasViewedDataNotice: true
        )
        await appState.createSpirit(selectedOption: .variable)
        XCTAssertEqual(appState.phase, .ready)

        return (appState, MockOnboardingChatService())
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
}
