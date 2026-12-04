import Foundation
import SwiftData

@MainActor
final class AppEnvironment {
    let dateProvider: any DateProvider
    let auth: any AuthServiceProtocol
    let bootstrapService: any BootstrapServiceProtocol
    let agreementGate: any AgreementGateServiceProtocol
    let hatchService: any HatchServiceProtocol
    let chatService: any ChatServiceProtocol
    let messagesService: any MessagesServiceProtocol
    let memoryService: any MemoryServiceProtocol
    let craftService: any CraftServiceProtocol
    let askService: any AskServiceProtocol
    let speechService: any SpeechServiceProtocol
    let socialService: any SocialServiceProtocol
    let visitCardService: any VisitCardServiceProtocol
    let settingsService: any SettingsServiceProtocol
    let recallService: any RecallServiceProtocol
    let ownSpiritService: (any OwnSpiritRemoteService)?
    let spiritChatService: (any SpiritChatRemoteService)?
    let wizardService: any WizardRemoteService
    let feedbackService: any FeedbackServiceProtocol
    let modelContainer: ModelContainer
    let usesRemoteAPI: Bool
    let apiBaseURL: URL?
    let healthLiveProbe: (@Sendable () async throws -> String)?

    init(
        dateProvider: any DateProvider = SystemDateProvider(),
        auth: any AuthServiceProtocol = MockAuthService(),
        bootstrapService: any BootstrapServiceProtocol = MockBootstrapService(),
        agreementGate: any AgreementGateServiceProtocol = MockAgreementGateService(),
        hatchService: any HatchServiceProtocol = MockHatchService(),
        chatService: any ChatServiceProtocol = MockChatService(),
        messagesService: any MessagesServiceProtocol = MockMessagesService(),
        memoryService: any MemoryServiceProtocol = MockMemoryService(),
        craftService: any CraftServiceProtocol = MockCraftService(),
        askService: any AskServiceProtocol = MockAskService(),
        speechService: any SpeechServiceProtocol = MockSpeechService(),
        socialService: any SocialServiceProtocol = MockSocialService(),
        visitCardService: any VisitCardServiceProtocol = MockVisitCardService(),
        settingsService: any SettingsServiceProtocol = MockSettingsService(),
        recallService: any RecallServiceProtocol = MockRecallService(),
        ownSpiritService: (any OwnSpiritRemoteService)? = nil,
        spiritChatService: (any SpiritChatRemoteService)? = nil,
        wizardService: any WizardRemoteService = MockWizardService(),
        feedbackService: any FeedbackServiceProtocol = MockFeedbackService(),
        modelContainer: ModelContainer,
        usesRemoteAPI: Bool = false,
        apiBaseURL: URL? = nil,
        healthLiveProbe: (@Sendable () async throws -> String)? = nil
    ) {
        self.dateProvider = dateProvider
        self.auth = auth
        self.bootstrapService = bootstrapService
        self.agreementGate = agreementGate
        self.hatchService = hatchService
        self.chatService = chatService
        self.messagesService = messagesService
        self.memoryService = memoryService
        self.craftService = craftService
        self.askService = askService
        self.speechService = speechService
        self.socialService = socialService
        self.visitCardService = visitCardService
        self.settingsService = settingsService
        self.recallService = recallService
        self.ownSpiritService = ownSpiritService
        self.spiritChatService = spiritChatService
        self.wizardService = wizardService
        self.feedbackService = feedbackService
        self.modelContainer = modelContainer
        self.usesRemoteAPI = usesRemoteAPI
        self.apiBaseURL = apiBaseURL
        self.healthLiveProbe = healthLiveProbe
    }

    func makeLocalStore() -> LocalStore {
        LocalStore(modelContainer: modelContainer)
    }

    func makeAppState(
        sessionStore: SessionStore = SessionStore(),
        bootstrapCoordinator: BootstrapCoordinator = BootstrapCoordinator(),
        syncCoordinator: SyncCoordinator? = nil
    ) -> AppState {
        AppState(
            auth: auth,
            localStore: makeLocalStore(),
            bootstrapService: bootstrapService,
            agreementGate: agreementGate,
            hatchService: hatchService,
            chatService: chatService,
            messagesService: messagesService,
            memoryService: memoryService,
            craftService: craftService,
            askService: askService,
            speechService: speechService,
            socialService: socialService,
            visitCardService: visitCardService,
            settingsService: settingsService,
            recallService: recallService,
            ownSpiritService: ownSpiritService,
            spiritChatService: spiritChatService,
            wizardService: wizardService,
            feedbackService: feedbackService,
            sessionStore: sessionStore,
            bootstrapCoordinator: bootstrapCoordinator,
            syncCoordinator: syncCoordinator,
            usesRemoteAPI: usesRemoteAPI,
            apiBaseURL: apiBaseURL,
            healthLiveProbe: healthLiveProbe
        )
    }

    static var preview: AppEnvironment {
        AppEnvironment(modelContainer: try! KelinModelContainerFactory.makeInMemoryContainer())
    }

    static func makeDefault() throws -> AppEnvironment {
        let config = try AppConfig.load()
        let auth = SupabaseAuthService(config: config)
        let client = APIClient(config: config, auth: auth)
        return AppEnvironment(
            auth: auth,
            bootstrapService: APIBootstrapService(client: client),
            agreementGate: LocalAgreementGateService(),
            hatchService: APIHatchService(client: client),
            chatService: APIChatService(client: client, apiBaseURL: config.apiBaseURL),
            messagesService: APIMessagesService(client: client),
            memoryService: APIMemoryService(client: client),
            craftService: APICraftService(client: client),
            askService: APIAskService(client: client),
            speechService: APISpeechService(client: client, apiBaseURL: config.apiBaseURL),
            socialService: APISocialService(client: client),
            visitCardService: APIVisitCardService(client: client),
            settingsService: APISettingsService(client: client),
            recallService: APIRecallService(client: client),
            ownSpiritService: APIOwnSpiritService(client: client),
            spiritChatService: APISpiritChatService(client: client),
            wizardService: APIWizardService(client: client),
            feedbackService: APIFeedbackService(client: client),
            modelContainer: try KelinModelContainerFactory.makeDefaultContainer(),
            usesRemoteAPI: true,
            apiBaseURL: config.apiBaseURL,
            healthLiveProbe: { try await client.checkHealthLive() }
        )
    }
}
