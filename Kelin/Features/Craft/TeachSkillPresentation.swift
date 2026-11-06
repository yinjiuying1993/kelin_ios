import Foundation

struct TeachSkillDraft: Equatable, Sendable {
    static let titleLimit = 24

    var title: String
    var keywords: String
    var detail: String
    var referenceLinks: String

    static let empty = TeachSkillDraft(
        title: "",
        keywords: "",
        detail: "",
        referenceLinks: ""
    )
}

enum TeachSkillImpartPhase: Equatable {
    case idle
    case teaching
    case recordingKeywords
    case completed
}
