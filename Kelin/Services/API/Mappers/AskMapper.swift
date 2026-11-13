import Foundation

enum AskMapper {
    static func mapTurn(_ dto: AskTurnDTO) -> AskTurn {
        AskTurn(role: dto.role, text: dto.text)
    }

    static func mapQuestionRecord(_ dto: AskQuestionRecordDTO) -> AskQuestionRecord {
        AskQuestionRecord(
            id: dto.id,
            question: dto.question,
            spiritName: dto.spiritName,
            spiritID: dto.spiritID,
            official: dto.official,
            rankName: dto.rankName,
            skillTitle: Self.normalizedSkillTitle(dto.skillTitle),
            rated: dto.rated,
            rating: dto.rating,
            turns: (dto.turns ?? []).map(mapTurn)
        )
    }

    static func mapSubmitResult(_ dto: AskSubmitQuestionResultDTO) -> AskSubmitQuestionResult {
        AskSubmitQuestionResult(
            matched: dto.matched,
            question: dto.question.map(mapQuestionRecord)
        )
    }

    static func mapReviewSnapshot(_ record: AskQuestionRecord) -> AskReviewSnapshot {
        let rank = record.rankName ?? String(localized: "门边学徒")
        let answerer = "\(record.spiritName) \(String(localized: "为你解答"))"
        return AskReviewSnapshot(
            questionID: record.id,
            question: record.question,
            answerer: answerer,
            skillTitle: record.skillTitle,
            rankTitle: rank
        )
    }

    static func mapAnswerContent(_ record: AskQuestionRecord) -> AskAnswerContent {
        let turns = normalizedTurns(for: record)
        let spiritTexts = turns.filter { $0.role == "spirit" }.map(\.text)
        let paragraphs = spiritTexts.isEmpty
            ? [String(localized: "问艺回复")]
            : spiritTexts
        let rank = record.rankName ?? String(localized: "门边学徒")
        return AskAnswerContent(
            questionID: record.id,
            question: record.question,
            answererName: record.spiritName,
            skillTitle: record.skillTitle,
            rankTitle: rank,
            sceneBadge: String(localized: "问艺 · 初见"),
            answerParagraphs: paragraphs,
            closingNote: "",
            skillFooter: String(localized: "问艺记录"),
            timeFooter: String(localized: "刚刚"),
            reviewRecordID: record.id.uuidString.lowercased(),
            turns: turns,
            isReviewPending: !record.rated,
            official: record.official
        )
    }

    static func mapDetailContent(_ record: AskQuestionRecord) -> AskQuestionDetailContent {
        var detailTurns: [AskDetailTurn] = []
        var userIndex = 0
        var spiritIndex = 0
        for turn in normalizedTurns(for: record) {
            switch turn.role {
            case "user":
                detailTurns.append(
                    .user(
                        AskDetailUserTurn(
                            phase: userIndex == 0 ? .initial : .followUp,
                            text: turn.text
                        )
                    )
                )
                userIndex += 1
            case "spirit":
                detailTurns.append(
                    .spirit(
                        AskDetailSpiritTurn(
                            answererName: record.spiritName,
                            spiritPublicID: record.spiritID,
                            replyKind: spiritIndex == 0 ? .firstAnswer : .continuation,
                            skillTitle: spiritIndex == 0 && !record.skillTitle.isEmpty ? record.skillTitle : nil,
                            skillSubtitle: spiritIndex == 0 ? nil : String(localized: "问艺记录"),
                            rankTitle: spiritIndex == 0 ? record.rankName : nil,
                            skillSymbol: spiritIndex == 0 ? "book.closed" : "bubble.left.and.bubble.right",
                            trailingTime: spiritIndex == 0
                                ? String(localized: "首答")
                                : String(localized: "刚刚"),
                            paragraphs: [turn.text]
                        )
                    )
                )
                spiritIndex += 1
            default:
                continue
            }
        }

        let pending = !record.rated
        let reviewLocked: AskDetailReviewLocked? = pending ? nil : lockedReview(for: record)

        return AskQuestionDetailContent(
            id: record.id.uuidString.lowercased(),
            sceneBadge: String(localized: "问艺 · 完整记录"),
            turns: detailTurns,
            reviewLocked: reviewLocked,
            isReviewPending: pending,
            footnote: String(localized: "本次多轮解答已收录至全部问答历史 · 点击精灵名可查看公开技能"),
            official: record.official
        )
    }

    private static func normalizedTurns(for record: AskQuestionRecord) -> [AskTurn] {
        if !record.turns.isEmpty {
            return record.turns
        }
        return [
            AskTurn(role: "user", text: record.question),
            AskTurn(role: "spirit", text: String(localized: "问艺回复")),
        ]
    }

    static func displayTurns(for content: AskAnswerContent) -> [AskTurn] {
        if !content.turns.isEmpty {
            return content.turns
        }
        return [
            AskTurn(role: "user", text: content.question),
            AskTurn(role: "spirit", text: content.answerParagraphs.joined(separator: "\n")),
        ]
    }

    private static func lockedReview(for record: AskQuestionRecord) -> AskDetailReviewLocked {
        let rating = record.rating ?? String(localized: "满意")
        return AskDetailReviewLocked(
            ratingTitle: rating,
            experienceNote: String(localized: "历练 +1"),
            imprintNote: String(localized: "已为这次问艺留下评价"),
            letter: nil
        )
    }

    static func mapRecent(_ dto: AskRecentQuestionsDTO) -> [AskQuestionRecord] {
        dto.items.map(mapQuestionRecord)
    }

    static func mapListPage(_ dto: AskQuestionListPageDTO) -> AskQuestionListPage {
        AskQuestionListPage(
            items: dto.items.map(mapQuestionRecord),
            nextCursor: dto.nextCursor,
            hasMore: dto.hasMore
        )
    }

    static func mapSpiritPublicProfile(_ dto: SpiritPublicProfileDTO) -> SpiritPublicProfile {
        SpiritPublicProfile(
            id: dto.id,
            name: dto.name,
            helpCount: dto.helpCount,
            skills: dto.skills.map {
                SpiritPublicSkill(title: $0.title, rankName: $0.rankName)
            },
            displayName: dto.displayName,
            avatarURL: dto.avatarURL
        )
    }

    static func presentationProfile(_ profile: SpiritPublicProfile) -> AskSpiritProfile {
        let displayName = profile.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return AskSpiritProfile(
            name: displayName.isEmpty ? profile.name : displayName,
            subtitle: String(localized: "AI 伴生精灵"),
            helpCount: profile.helpCount,
            publicSkills: profile.skills.enumerated().map { index, skill in
                let style = Self.publicSkillStyle(at: index)
                let rank = skill.rankName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return AskSpiritPublicSkill(
                    id: skill.title,
                    title: skill.title,
                    rankTitle: rank,
                    summary: "",
                    symbol: style.symbol,
                    rankTint: style.tint
                )
            },
            avatarURL: profile.avatarURL
        )
    }

    private static func publicSkillStyle(at index: Int) -> (symbol: String, tint: AskSpiritSkillRankTint) {
        switch index % 2 {
        case 0:
            ("aqi.medium", .cold)
        default:
            ("square.and.pencil", .warm)
        }
    }

    private static func normalizedSkillTitle(_ raw: String?) -> String {
        raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}
