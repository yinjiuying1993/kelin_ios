import Foundation

actor MockAskService: AskServiceProtocol {
    private var submittedRatings: [UUID: String] = [:]

    func submitQuestion(clientID: UUID, text: String) async throws -> AskSubmitQuestionResult {
        _ = clientID
        let normalized = try AskQuestionRules.normalizedQuestionText(text)
        if normalized.contains("接不住") {
            return AskSubmitQuestionResult(matched: false, question: nil)
        }

        let questionID = UUID()
        let spiritName = String(localized: "雾生")
        let record = AskQuestionRecord(
            id: questionID,
            question: normalized,
            spiritName: spiritName,
            spiritID: AskSpiritPublicID.mockID(forSpiritName: spiritName),
            rankName: String(localized: "上手匠人"),
            rated: false,
            rating: nil,
            turns: [
                AskTurn(role: "user", text: normalized),
                AskTurn(role: "spirit", text: String(localized: "问艺回复")),
            ]
        )
        return AskSubmitQuestionResult(matched: true, question: record)
    }

    func fetchRecentQuestions() async throws -> [AskQuestionRecord] {
        AskBoard.sample.recent.map(mockRecord(from:))
    }

    func listQuestions(view: String, cursor: String?) async throws -> AskQuestionListPage {
        _ = cursor
        let board = AskHistoryBoard.sample
        let filteredItems: [AskHistoryItem]
        switch view {
        case "rated":
            filteredItems = board.filtered(.reviewed)
        case "unrated":
            filteredItems = board.filtered(.pending)
        default:
            filteredItems = board.items
        }
        return AskQuestionListPage(
            items: filteredItems.map { mockRecord(from: $0) },
            nextCursor: nil,
            hasMore: false
        )
    }

    private func mockRecord(from sample: AskRecord) -> AskQuestionRecord {
        let spiritName = mockSpiritName(for: sample.id)
        return AskQuestionRecord(
            id: mockUUID(for: sample.id),
            question: sample.question,
            spiritName: spiritName,
            spiritID: AskSpiritPublicID.mockID(forSpiritName: spiritName),
            rankName: sample.rankTitle,
            skillTitle: sample.skillTitle,
            rated: sample.review != .pending,
            rating: mockRating(from: sample.review),
            turns: []
        )
    }

    private func mockRecord(from item: AskHistoryItem) -> AskQuestionRecord {
        let spiritName = mockSpiritName(for: item.id)
        return AskQuestionRecord(
            id: mockUUID(for: item.id),
            question: item.question,
            spiritName: spiritName,
            spiritID: AskSpiritPublicID.mockID(forSpiritName: spiritName),
            rankName: item.rankTitle,
            skillTitle: item.skillTitle,
            rated: item.review != .pending,
            rating: mockHistoryRating(item.review),
            turns: []
        )
    }

    private func mockUUID(for sampleID: String) -> UUID {
        switch sampleID {
        case "rain":
            UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
        case "tea", "tea-old":
            UUID(uuidString: "00000000-0000-4000-8000-000000000002")!
        case "notes", "ledger":
            UUID(uuidString: "00000000-0000-4000-8000-000000000003")!
        case "wind":
            UUID(uuidString: "00000000-0000-4000-8000-000000000004")!
        case "ink":
            UUID(uuidString: "00000000-0000-4000-8000-000000000005")!
        case "forest":
            UUID(uuidString: "00000000-0000-4000-8000-000000000006")!
        default:
            UUID(uuidString: "00000000-0000-4000-8000-000000000099")!
        }
    }

    private func mockSpiritName(for sampleID: String) -> String {
        switch sampleID {
        case "rain", "forest":
            String(localized: "雾生")
        case "tea", "tea-old":
            String(localized: "夜山")
        case "wind":
            String(localized: "流风")
        case "ink":
            String(localized: "寒潭")
        default:
            String(localized: "素纸")
        }
    }

    private func mockRating(from review: AskReview) -> String? {
        if case let .pleased(label) = review { return label }
        return nil
    }

    private func mockHistoryRating(_ status: AskHistoryReviewStatus) -> String? {
        switch status {
        case .pending:
            nil
        case .verySatisfied:
            "非常满意"
        case .satisfied:
            "满意"
        case .slightlyLacking:
            "不满意"
        }
    }

    func fetchQuestion(questionID: UUID) async throws -> AskQuestionRecord {
        if let sample = mockDetail(for: questionID) {
            return applyingSubmittedRating(sample)
        }
        throw AppError.notFound
    }

    func sendFollowUpTurn(questionID: UUID, clientID: UUID, text: String) async throws -> String {
        _ = clientID
        _ = questionID
        let normalized = try AskQuestionRules.normalizedTurnText(text)
        if normalized.contains("已评价") {
            throw AppError.askClosed
        }
        return String(localized: "问艺回复")
    }

    func submitRating(questionID: UUID, clientID: UUID, rating: String) async throws -> String {
        _ = clientID
        guard V3PublicContract.askRatings.contains(rating) else {
            throw AppError.invalidInput(craftFieldKey: nil)
        }
        if let existing = submittedRatings[questionID] {
            return existing
        }
        if let record = try? await fetchQuestion(questionID: questionID), record.rated, let existing = record.rating {
            submittedRatings[questionID] = existing
            return existing
        }
        submittedRatings[questionID] = rating
        return rating
    }

    private func applyingSubmittedRating(_ record: AskQuestionRecord) -> AskQuestionRecord {
        guard let rating = submittedRatings[record.id] else { return record }
        return AskQuestionRecord(
            id: record.id,
            question: record.question,
            spiritName: record.spiritName,
            spiritID: record.spiritID,
            rankName: record.rankName,
            skillTitle: record.skillTitle,
            rated: true,
            rating: rating,
            turns: record.turns
        )
    }

    func fetchSpiritPublicProfile(spiritID: UUID) async throws -> SpiritPublicProfile {
        if let profile = mockPublicProfiles[spiritID] {
            return profile
        }
        throw AppError.notFound
    }

    private var mockPublicProfiles: [UUID: SpiritPublicProfile] {
        let fogID = AskSpiritPublicID.mockID(forSpiritName: String(localized: "雾生"))
        return [
            fogID: SpiritPublicProfile(
                id: fogID,
                name: String(localized: "雾生"),
                helpCount: 2,
                skills: [
                    SpiritPublicSkill(title: String(localized: "泡茶"), rankName: String(localized: "门边学徒")),
                    SpiritPublicSkill(title: String(localized: "温杯"), rankName: nil),
                ]
            ),
            AskSpiritPublicID.mockID(forSpiritName: String(localized: "素纸")): SpiritPublicProfile(
                id: AskSpiritPublicID.mockID(forSpiritName: String(localized: "素纸")),
                name: String(localized: "素纸"),
                helpCount: 1,
                skills: []
            ),
        ]
    }

    private func mockDetail(for questionID: UUID) -> AskQuestionRecord? {
        if questionID == mockUUID(for: "rain"),
           let content = AskQuestionDetailContent.forRecord(id: "rain")
        {
            return record(from: content, questionID: questionID, spiritName: String(localized: "雾生"))
        }
        if let item = AskHistoryBoard.sample.items.first(where: { mockUUID(for: $0.id) == questionID }) {
            let turns = [
                AskTurn(role: "user", text: item.question),
                AskTurn(role: "spirit", text: String(localized: "问艺回复")),
            ]
            let spiritName = mockSpiritName(for: item.id)
            return AskQuestionRecord(
                id: questionID,
                question: item.question,
                spiritName: spiritName,
                spiritID: AskSpiritPublicID.mockID(forSpiritName: spiritName),
                rankName: item.rankTitle,
                skillTitle: item.skillTitle,
                rated: item.review != .pending,
                rating: mockHistoryRating(item.review),
                turns: turns
            )
        }
        return nil
    }

    private func record(
        from content: AskQuestionDetailContent,
        questionID: UUID,
        spiritName: String
    ) -> AskQuestionRecord {
        AskQuestionRecord(
            id: questionID,
            question: content.turns.compactMap { turn -> String? in
                if case let .user(user) = turn, user.phase == .initial { return user.text }
                return nil
            }.first ?? "",
            spiritName: spiritName,
            spiritID: AskSpiritPublicID.mockID(forSpiritName: spiritName),
            rankName: String(localized: "上手匠人"),
            skillTitle: content.turns.compactMap { turn -> String? in
                if case let .spirit(spirit) = turn, spirit.replyKind == .firstAnswer {
                    return spirit.skillTitle
                }
                return nil
            }.first ?? "",
            rated: !content.isReviewPending,
            rating: content.reviewLocked?.ratingTitle,
            turns: mockTurns(from: content)
        )
    }

    private func mockTurns(from content: AskQuestionDetailContent) -> [AskTurn] {
        content.turns.flatMap { turn -> [AskTurn] in
            switch turn {
            case let .user(user):
                [AskTurn(role: "user", text: user.text)]
            case let .spirit(spirit):
                [AskTurn(role: "spirit", text: spirit.paragraphs.joined(separator: "\n"))]
            }
        }
    }
}
