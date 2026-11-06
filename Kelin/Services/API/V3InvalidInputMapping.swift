import Foundation

/// 422 `INVALID_INPUT` 中 `error.details.field` 与传艺表单字段的对应关系。
enum CraftWriteInvalidField: String, Equatable, Sendable {
    case title
    case keywords
    case detail
    case referenceLinks

    init?(apiField: String) {
        switch apiField {
        case "title":
            self = .title
        case "keywords":
            self = .keywords
        case "detail":
            self = .detail
        case "reference_links":
            self = .referenceLinks
        default:
            return nil
        }
    }

    static func from(appError: AppError) -> CraftWriteInvalidField? {
        guard case let .invalidInput(craftFieldKey) = appError,
              let key = craftFieldKey
        else {
            return nil
        }
        return CraftWriteInvalidField(apiField: key)
    }

    var localizedValidationHint: String {
        switch self {
        case .title:
            String(localized: "标题需要再改一改。")
        case .keywords:
            String(localized: "关键词需要再改一改。")
        case .detail:
            String(localized: "正文需要再改一改。")
        case .referenceLinks:
            String(localized: "参考链接需要再改一改。")
        }
    }
}
