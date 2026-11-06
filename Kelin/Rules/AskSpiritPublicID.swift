import Foundation

enum AskSpiritPublicID {
    static func mockID(forSpiritName name: String) -> UUID {
        switch name {
        case String(localized: "雾生"):
            UUID(uuidString: "00000000-0000-4000-8000-0000000000a8")!
        case String(localized: "夜山"):
            UUID(uuidString: "00000000-0000-4000-8000-0000000000a9")!
        case String(localized: "流风"):
            UUID(uuidString: "00000000-0000-4000-8000-0000000000aa")!
        case String(localized: "寒潭"):
            UUID(uuidString: "00000000-0000-4000-8000-0000000000ab")!
        case String(localized: "素纸"):
            UUID(uuidString: "00000000-0000-4000-8000-0000000000ac")!
        default:
            UUID(uuidString: "00000000-0000-4000-8000-0000000000af")!
        }
    }
}
