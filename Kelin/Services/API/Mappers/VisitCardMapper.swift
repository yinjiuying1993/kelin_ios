import Foundation

enum VisitCardMapper {
    static func mapDraft(_ dto: VisitCardDraftDTO) throws -> VisitCardDraft {
        guard let status = VisitCardDraftStatus(rawValue: dto.status) else {
            throw AppError.decoding
        }
        return VisitCardDraft(
            status: status,
            body: dto.body,
            voice: media(
                key: dto.voiceKey,
                seconds: dto.voiceSeconds,
                title: dto.voiceTitle,
                caption: nil,
                url: dto.voiceURL
            ),
            image: media(
                key: dto.imageKey,
                seconds: nil,
                title: dto.imageTitle,
                caption: dto.imageCaption,
                url: dto.imageURL
            )
        )
    }

    static func mapRow(_ dto: VisitCardRowDTO) throws -> VisitCardRow {
        guard let kind = VisitCardKind(rawValue: dto.kind),
              let stage = SpiritStage(rawValue: dto.peer.stage) else {
            throw AppError.decoding
        }
        let replyStatus = try dto.replyStatus.map { raw -> VisitCardReplyStatus in
            guard let status = VisitCardReplyStatus(rawValue: raw) else {
                throw AppError.decoding
            }
            return status
        }
        return VisitCardRow(
            id: dto.id,
            unread: dto.unread,
            kind: kind,
            official: dto.official,
            occurredAt: dto.occurredAt,
            peer: VisitCardPeer(title: dto.peer.title, stage: stage),
            isDefault: dto.isDefault,
            body: dto.body,
            voice: media(
                key: dto.voiceKey,
                seconds: dto.voiceSeconds,
                title: dto.voiceTitle,
                caption: nil,
                url: dto.voiceURL
            ),
            image: media(
                key: dto.imageKey,
                seconds: nil,
                title: dto.imageTitle,
                caption: dto.imageCaption,
                url: dto.imageURL
            ),
            replyTitle: dto.replyTitle,
            replyStatus: replyStatus
        )
    }

    static func mapPage(_ dto: VisitCardPageDTO) throws -> SocialPage<VisitCardRow> {
        SocialPage(
            items: try dto.items.map(mapRow),
            nextCursor: dto.nextCursor,
            hasMore: dto.hasMore,
            snapshotAt: Date()
        )
    }

    static func mapDetail(_ dto: VisitCardDetailDTO) throws -> VisitCardDetail {
        VisitCardDetail(
            row: try mapRow(dto.row),
            reply: dto.reply.map { reply in
                VisitCardReply(
                    body: reply.body,
                    voice: media(
                        key: reply.voiceKey,
                        seconds: reply.voiceSeconds,
                        title: reply.voiceTitle,
                        caption: nil,
                        url: reply.voiceURL
                    ),
                    image: media(
                        key: reply.imageKey,
                        seconds: nil,
                        title: reply.imageTitle,
                        caption: reply.imageCaption,
                        url: reply.imageURL
                    )
                )
            }
        )
    }

    static func mapUpload(_ dto: VisitCardUploadDTO) -> VisitCardUploadTicket {
        VisitCardUploadTicket(
            objectKey: dto.objectKey,
            putURL: dto.putURL,
            expiresAt: dto.expiresAt
        )
    }

    static func footprintCard(
        from row: VisitCardRow,
        box: VisitCardBox,
        apiBaseURL: URL?
    ) -> FootprintVisitCard {
        let stage = SocialPresentationRules.footprintStageBadge(row.peer.stage)
        let timeLabel = row.official
            ? String(localized: "浅浅偶遇")
            : VisitCardTime.display(row.occurredAt)
        let hidesSentCard = box == .outbox && row.kind == .visit
        let peerReplied = box == .outbox
            && !row.official
            && (row.kind == .late || row.replyStatus == .returned || row.replyStatus == .late)
        let quote = row.body?.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayQuote = hidesSentCard || peerReplied
            ? ""
            : ((quote?.isEmpty == false) ? quote! : String(localized: "它来看你了。"))
        let voice = hidesSentCard || peerReplied ? nil : voiceMemo(row.voice, apiBaseURL: apiBaseURL)
        let imageToken = hidesSentCard || peerReplied ? nil : token(row.image, apiBaseURL: apiBaseURL)
        let replyVoice = peerReplied && row.kind == .late ? voiceMemo(row.voice, apiBaseURL: apiBaseURL) : nil
        let replyToken = peerReplied && row.kind == .late ? token(row.image, apiBaseURL: apiBaseURL) : nil
        let lateBody = (quote?.isEmpty == false) ? quote : nil
        let shortName = VisitCardTime.replyShortName(title: row.replyTitle, body: nil)
        let canReply = box == .inbox && !row.official && row.kind == .visit && row.replyStatus == nil

        var statusLine: String?
        var quietLine: String?
        var waitingLine: String?
        var replyTitle: String?
        var replyHint: String?

        if row.official {
            quietLine = String(localized: "自然游弋的精灵，无需负担回礼")
        } else if row.kind == .late {
            statusLine = String(localized: "晚到的回复")
        } else if row.replyStatus == .open {
            statusLine = String(localized: "已托它带回一张「\(shortName)」卡片")
        } else if row.replyStatus == .returned {
            statusLine = String(localized: "已经带回「\(shortName)」")
        } else if box == .outbox {
            waitingLine = String(localized: "它去过，对方还没回。")
        }

        if canReply {
            replyTitle = SocialPresentationRules.replyCardTitle()
            replyHint = String(localized: "可让灵体下次出游捎去回礼")
        }

        let title = box == .outbox && row.kind == .visit
            ? String(localized: "去了「\(row.peer.title)」家")
            : row.peer.title

        return FootprintVisitCard(
            id: row.id.uuidString,
            lane: box == .inbox ? .inbound : .outbound,
            symbolName: row.official ? "hare" : (box == .outbox ? "location" : "aqi.medium"),
            symbolTint: row.official ? .warm : (box == .outbox ? .accent : .cold),
            title: title,
            stage: stage,
            timeLabel: timeLabel,
            encounterBadge: row.official ? String(localized: "浅浅偶遇") : nil,
            showsUnread: row.unread,
            quote: displayQuote,
            quoteEmphasized: row.unread,
            sentCaption: nil,
            voice: voice,
            token: imageToken,
            replyHint: replyHint,
            replyTitle: replyTitle,
            statusLine: statusLine,
            quietLine: quietLine,
            echoCaption: (replyVoice != nil || replyToken != nil || lateBody != nil) && peerReplied && row.kind == .late
                ? String(localized: "对方灵体带回的温声")
                : nil,
            echoBody: peerReplied && row.kind == .late ? lateBody : nil,
            replyVoice: replyVoice,
            replyToken: replyToken,
            expandsReply: peerReplied,
            waitingLine: waitingLine,
            postcardID: row.id
        )
    }

    static func applyingReply(
        _ detail: VisitCardDetail,
        to card: FootprintVisitCard,
        apiBaseURL: URL?
    ) -> FootprintVisitCard {
        var updated = card
        let reply = detail.reply
        let late = detail.row.kind == .late
        let body = (reply?.body ?? (late ? detail.row.body : nil))?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let voice = voiceMemo(reply?.voice ?? (late ? detail.row.voice : nil), apiBaseURL: apiBaseURL)
        let image = token(reply?.image ?? (late ? detail.row.image : nil), apiBaseURL: apiBaseURL)
        updated.echoCaption = String(localized: "对方灵体带回的温声")
        if let body, !body.isEmpty {
            updated.echoBody = body
        } else if voice == nil, image == nil {
            updated.echoBody = String(localized: "对方回了一张卡片")
        } else {
            updated.echoBody = nil
        }
        updated.replyVoice = voice
        updated.replyToken = image
        updated.expandsReply = true
        return updated
    }

    static func rewrittenURL(_ url: URL?, apiBaseURL: URL?) -> URL? {
        guard let url else { return nil }
        guard let apiBaseURL else { return url }
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.host == VoiceRules.playbackHostToRewrite else {
            return url
        }
        components.scheme = apiBaseURL.scheme
        components.host = apiBaseURL.host
        components.port = apiBaseURL.port
        return components.url ?? url
    }

    private static func media(
        key: String?,
        seconds: Int?,
        title: String?,
        caption: String?,
        url: URL?
    ) -> VisitCardMedia? {
        let trimmedTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCaption = caption?.trimmingCharacters(in: .whitespacesAndNewlines)
        if key == nil, seconds == nil, url == nil,
           trimmedTitle?.isEmpty != false, trimmedCaption?.isEmpty != false {
            return nil
        }
        return VisitCardMedia(
            key: key,
            seconds: seconds,
            title: trimmedTitle?.isEmpty == false ? trimmedTitle : nil,
            caption: trimmedCaption?.isEmpty == false ? trimmedCaption : nil,
            url: url
        )
    }

    private static func voiceMemo(_ media: VisitCardMedia?, apiBaseURL: URL?) -> FootprintVoiceMemo? {
        guard let media, media.seconds != nil || media.url != nil || media.key != nil else { return nil }
        let seconds = media.seconds ?? 0
        let clock = "\(seconds / 60):\(String(format: "%02d", seconds % 60))"
        let title = media.title ?? ""
        return FootprintVoiceMemo(
            duration: clock,
            title: title,
            caption: String(localized: "致语"),
            playbackURL: rewrittenURL(media.url, apiBaseURL: apiBaseURL)
        )
    }

    private static func token(_ media: VisitCardMedia?, apiBaseURL: URL?) -> FootprintToken? {
        guard let media, media.url != nil || media.key != nil else { return nil }
        return FootprintToken(
            title: media.title ?? String(localized: "信物"),
            subtitle: media.caption ?? "",
            imageURL: rewrittenURL(media.url, apiBaseURL: apiBaseURL)
        )
    }
}

enum VisitCardTime {
    static func display(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let clock = DateFormatter()
        clock.locale = Locale(identifier: "zh_CN")
        clock.dateFormat = "HH:mm"
        let time = clock.string(from: date)
        if calendar.isDateInToday(date) {
            return String(localized: "今天 \(time)")
        }
        if calendar.isDateInYesterday(date) {
            return String(localized: "昨天 \(time)")
        }
        let day = DateFormatter()
        day.locale = Locale(identifier: "zh_CN")
        day.dateFormat = "M月d日"
        return "\(day.string(from: date)) \(time)"
    }

    static func replyShortName(title: String?, body: String?) -> String {
        let trimmedTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmedTitle.isEmpty {
            return String(trimmedTitle.prefix(12))
        }
        let trimmedBody = body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmedBody.isEmpty {
            return String(trimmedBody.prefix(12))
        }
        return String(localized: "一张卡片")
    }
}
