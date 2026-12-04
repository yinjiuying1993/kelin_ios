import Foundation

typealias LetterID = UUID

enum RoomTab: Hashable, Sendable {
    case speak
    case craft
    case ask
    case wizard
}

enum CraftRoute: Hashable, Sendable {
    case teachSkill
    case skillDetail(String)
    case redeem
    case selfTest(CraftSelfTestContext)
}

enum AskRoute: Hashable, Sendable {
    case composeQuestion
    case matching(String)
    case answer(AskAnswerContent)
    case unmatched(String)
    case review(String)
    case allQuestions
    case questionDetail(String)
    case spiritDetail(String, official: Bool)
    case spiritChat(String, String)
}

enum WizardRoute: Hashable, Sendable {
    case peach
    case peachWaiting(WizardBirthChartRequest)
    case peachResult(UUID)
    case ziwei
    case ziweiWaiting(WizardBirthChartRequest)
    case ziweiResult(UUID)
    case divination
    case divinationWaiting(WizardDivinationRequest)
    case divinationResult(UUID)
    case tarot
    case tarotWaiting(WizardTarotRequest)
    case tarotResult(UUID)
}

enum Route: Hashable, Sendable {
    case chat
    case memory
    case messages
    case social
    case settings
    case feedback
    case ownSpirit
    #if DEBUG
    case debug
    #endif

    static var includesDebugRoute: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }
}

enum SheetRoute: Identifiable, Equatable, Sendable {
    case letter(LetterID)
    case memoryDetail(UUID)
    case editMemory(UUID)
    case renameSpirit
    case addFriend
    case friendDetail(UUID)
    case permission(PermissionKind)

    var id: String {
        switch self {
        case let .letter(id):
            "letter-\(id.uuidString)"
        case let .memoryDetail(id):
            "memoryDetail-\(id.uuidString)"
        case let .editMemory(id):
            "editMemory-\(id.uuidString)"
        case .renameSpirit:
            "renameSpirit"
        case .addFriend:
            "addFriend"
        case let .friendDetail(id):
            "friendDetail-\(id.uuidString)"
        case let .permission(kind):
            "permission-\(kind.rawValue)"
        }
    }
}

@MainActor
@Observable
final class AppRouter {
    var roomTab: RoomTab = .speak
    var path: [Route] = []
    var craftPath: [CraftRoute] = []
    var askPath: [AskRoute] = []
    var wizardPath: [WizardRoute] = []
    var sheet: SheetRoute?

    func select(_ tab: RoomTab) {
        roomTab = tab
    }

    func push(_ route: Route) {
        path.append(route)
    }

    func pop() {
        guard !path.isEmpty else {
            return
        }
        path.removeLast()
    }

    func pushCraft(_ route: CraftRoute) {
        craftPath.append(route)
    }

    func popCraft() {
        guard !craftPath.isEmpty else {
            return
        }
        craftPath.removeLast()
    }

    func pushAsk(_ route: AskRoute) {
        askPath.append(route)
    }

    func popAsk() {
        guard !askPath.isEmpty else {
            return
        }
        askPath.removeLast()
    }

    func pushWizard(_ route: WizardRoute) {
        wizardPath.append(route)
    }

    func popWizard() {
        guard !wizardPath.isEmpty else {
            return
        }
        wizardPath.removeLast()
    }

    func replaceWizardTop(with route: WizardRoute) {
        guard !wizardPath.isEmpty else {
            wizardPath.append(route)
            return
        }
        wizardPath[wizardPath.count - 1] = route
    }

    func popWizardToRoot() {
        wizardPath.removeAll()
    }

    func present(_ sheet: SheetRoute) {
        self.sheet = sheet
    }

    func dismissSheet() {
        sheet = nil
    }

    func reset() {
        roomTab = .speak
        path.removeAll()
        craftPath.removeAll()
        askPath.removeAll()
        sheet = nil
    }
}
