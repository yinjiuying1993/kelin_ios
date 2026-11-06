import Foundation

actor MockHatchService: HatchServiceProtocol {
    enum Mode: Sendable {
        case success(EggType)
        case businessError(AppError)
    }

    private var mode: Mode = .success(.warm)
    private var delay: Duration?
    private(set) var requests: [CreateSpiritRequest] = []

    init(mode: Mode = .success(.warm), delay: Duration? = nil) {
        self.mode = mode
        self.delay = delay
    }

    func setMode(_ mode: Mode) {
        self.mode = mode
    }

    func setDelay(_ delay: Duration?) {
        self.delay = delay
    }

    func recordedRequests() -> [CreateSpiritRequest] {
        requests
    }

    func createSpirit(_ request: CreateSpiritRequest) async throws -> CreateSpiritResult {
        if let delay {
            try await Task.sleep(for: delay)
        }

        try Task.checkCancellation()
        requests.append(request)

        switch mode {
        case let .success(egg):
            return Self.makeSuccess(for: request, egg: egg)
        case let .businessError(error):
            throw error
        }
    }

    private static func makeSuccess(
        for request: CreateSpiritRequest,
        egg: EggType
    ) -> CreateSpiritResult {
        let timestamp = Date(timeIntervalSince1970: 1_700_010_000)
        let spiritID = UUID(uuidString: "00000000-0000-0000-0000-000000000101")!

        let spirit = Spirit(
            id: spiritID,
            userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
            name: request.name,
            egg: egg,
            inviteCode: "ABCD2345",
            stage: .whelp,
            status: .home,
            preferences: SpiritPreferences(
                ttsOn: false,
                pushOn: false,
                visitOn: true,
                dndStart: "23:00",
                dndEnd: "08:00",
                timezone: "Asia/Shanghai",
                defaultCity: nil,
                locationWeatherOn: false,
                remoteSearchOn: true
            ),
            awayUntil: nil,
            studyUntil: nil,
            lastInteractAt: timestamp,
            createdAt: timestamp,
            updatedAt: timestamp,
            version: 1
        )

        return CreateSpiritResult(
            spirit: spirit,
            onboarding: OnboardingState(
                required: false,
                step: 0,
                totalSteps: 0,
                completedAt: nil
            ),
            snapshotVersion: 1
        )
    }
}
