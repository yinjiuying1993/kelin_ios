import XCTest
@testable import Kelin

final class SpiritChatDTOTests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testOwnSpiritKeepsPreviousShapeWhenNicknameIsNull() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a8",
          "name": "娜美",
          "nickname": null,
          "avatar_url": "https://kelin.invalid/spirit-avatar/default-1",
          "avatar_is_default": true,
          "stage": "formed",
          "companion_days": 4,
          "invite_code": "ABCD2345",
          "help_count": 0,
          "skills": [{ "title": "泡茶", "rank_name": "门边学徒" }],
          "future_field": true
        }
        """
        let dto = try decoder.decode(OwnSpiritProfileDTO.self, from: Data(json.utf8))
        let profile = SpiritChatMapper.mapOwn(dto)
        XCTAssertNil(profile.nickname)
        XCTAssertEqual(profile.displayName, "娜美")
        XCTAssertTrue(profile.avatarIsDefault)
        XCTAssertEqual(profile.skills.first?.rankName, "门边学徒")
    }

    func testNicknameAndAvatarRequestsUseContractKeys() throws {
        let nickname = try APIDecoding.encodeBody(SpiritNicknameRequestDTO(nickname: "小名"))
        let avatar = try APIDecoding.encodeBody(SpiritAvatarUploadRequestDTO(contentBase64: "aGVsbG8="))
        XCTAssertEqual(try jsonObject(nickname)["nickname"] as? String, "小名")
        XCTAssertEqual(try jsonObject(avatar)["content_base64"] as? String, "aGVsbG8=")
        XCTAssertFalse((try jsonObject(avatar)["content_base64"] as? String ?? "").hasPrefix("data:"))
    }

    func testSpiritChatListDecodesSampleAndEmptyPage() throws {
        let json = """
        {
          "items": [
            {
              "thread_id": "00000000-0000-4000-8000-0000000000a4",
              "spirit_id": "00000000-0000-4000-8000-0000000000a6",
              "display_name": "小名",
              "avatar_url": "https://kelin.invalid/spirit-avatar/default-1",
              "peer_available": true,
              "text": "你好",
              "created_at": "2026-11-10T08:00:00Z",
              "unread": 1,
              "future_field": "keep"
            }
          ],
          "unread_total": 1,
          "has_more": false,
          "next_cursor": null
        }
        """
        let page = SpiritChatMapper.mapList(try decoder.decode(SpiritChatListPageDTO.self, from: Data(json.utf8)))
        XCTAssertEqual(page.items.count, 1)
        XCTAssertEqual(page.unreadTotal, 1)
        XCTAssertEqual(page.items[0].text, "你好")
        XCTAssertFalse(page.hasMore)

        let empty = """
        { "items": [], "unread_total": 0, "has_more": false, "next_cursor": null }
        """
        let emptyPage = try decoder.decode(SpiritChatListPageDTO.self, from: Data(empty.utf8))
        XCTAssertTrue(emptyPage.items.isEmpty)
        XCTAssertEqual(emptyPage.unreadTotal, 0)
    }

    func testOpenWithoutThreadDoesNotInventAnIdentifier() throws {
        let json = """
        {
          "thread_id": null,
          "peer_available": true,
          "display_name": "小名",
          "avatar_url": "https://kelin.invalid/spirit-avatar/default-1",
          "own_display_name": "娜美",
          "own_avatar_url": "https://kelin.invalid/spirit-avatar/default-2",
          "messages": []
        }
        """
        let opened = SpiritChatMapper.mapOpen(try decoder.decode(SpiritChatOpenDTO.self, from: Data(json.utf8)))
        XCTAssertNil(opened.threadID)
        XCTAssertTrue(opened.messages.isEmpty)
        XCTAssertEqual(opened.ownDisplayName, "娜美")
    }

    func testMessagePageSortsBySequence() throws {
        let json = """
        {
          "items": [
            {
              "id": "00000000-0000-4000-8000-0000000000b2",
              "seq": 2,
              "mine": false,
              "text": "后",
              "created_at": "2026-11-10T08:01:00Z"
            },
            {
              "id": "00000000-0000-4000-8000-0000000000b1",
              "seq": 1,
              "mine": true,
              "text": "先",
              "created_at": "2026-11-10T08:00:00Z"
            }
          ],
          "has_more": false,
          "next_cursor": null
        }
        """
        let page = SpiritChatMapper.mapMessages(
            try decoder.decode(SpiritChatMessagePageDTO.self, from: Data(json.utf8))
        )
        XCTAssertEqual(page.items.map(\.seq), [1, 2])
        XCTAssertEqual(page.items.map(\.text), ["先", "后"])
    }

    func testPublicProfileAcceptsDisplayFieldsAndExtraKeys() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a6",
          "name": "娜美",
          "display_name": "小名",
          "avatar_url": "https://kelin.invalid/spirit-avatar/default-1",
          "help_count": 2,
          "skills": [{ "title": "泡茶", "rank_name": "门边学徒" }],
          "invite_code": "must-not-fail-decode"
        }
        """
        let dto = try decoder.decode(SpiritPublicProfileDTO.self, from: Data(json.utf8))
        let profile = AskMapper.mapSpiritPublicProfile(dto)
        XCTAssertEqual(profile.displayName, "小名")
        XCTAssertEqual(profile.avatarURL, "https://kelin.invalid/spirit-avatar/default-1")
        XCTAssertEqual(profile.name, "娜美")
    }

    func testSpiritChatEndpointsStayOnReadPaths() {
        let spiritID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a6")!
        let threadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a4")!
        XCTAssertEqual(APIEndpoint.ownSpirit().path, "/spirits/me")
        XCTAssertEqual(APIEndpoint.restoreDefaultSpiritAvatar().method, .post)
        XCTAssertNil(APIEndpoint.restoreDefaultSpiritAvatar().body)
        XCTAssertEqual(
            APIEndpoint.spiritChats(cursor: nil).path,
            "/spirit-chats?limit=30"
        )
        XCTAssertEqual(
            APIEndpoint.spiritChat(spiritID: spiritID, cursor: "cursor-1").path,
            "/spirit-chats/by-spirit/00000000-0000-4000-8000-0000000000a6?limit=30&cursor=cursor-1"
        )
        XCTAssertEqual(
            APIEndpoint.spiritChatMessages(threadID: threadID, cursor: nil).path,
            "/spirit-chats/00000000-0000-4000-8000-0000000000a4/messages?limit=30"
        )
    }

    func testListTimeUsesTheCalendarDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertEqual(
            SpiritChatListTime.label(for: now, now: now, calendar: calendar),
            "22:13"
        )
        XCTAssertEqual(
            SpiritChatListTime.label(for: now.addingTimeInterval(-86_400), now: now, calendar: calendar),
            "昨天"
        )
        XCTAssertEqual(
            SpiritChatListTime.label(for: now.addingTimeInterval(-86_400 * 40), now: now, calendar: calendar),
            "10月5日"
        )
    }

    @MainActor
    func testMessageListUsesUnreadTotalAndKeepsRowsAfterFailure() async {
        let service = SpiritChatListProbe()
        let model = SpiritChatListViewModel(remote: service)
        await service.setPage(listPage(unread: 1, unreadTotal: 8, text: "夜里见"))
        await model.load()
        XCTAssertEqual(model.unreadTotal, 8)
        XCTAssertEqual(model.threads.map(\.name), ["小名"])
        XCTAssertEqual(model.threads.map(\.preview), ["夜里见"])
        XCTAssertFalse(model.failed)

        await service.failNext()
        await model.load()
        XCTAssertEqual(model.threads.map(\.name), ["小名"])
        XCTAssertEqual(model.unreadTotal, 8)
        XCTAssertFalse(model.threads.contains { $0.name == "夜山" })
    }

    @MainActor
    func testOpeningWithoutAThreadDoesNotCreateOneOrReadMessages() async {
        let service = SpiritChatOpenProbe(openResult: .empty)
        let model = SpiritChatViewModel(spiritID: service.spiritID.uuidString, peerName: "原名", remote: service)
        await model.load()
        let calls = await service.messageCalls
        XCTAssertEqual(calls, 0)
        XCTAssertNil(model.threadID)
        XCTAssertTrue(model.messages.isEmpty)
        XCTAssertEqual(model.peerName, "小名")
        XCTAssertTrue(model.canCompose)
    }

    @MainActor
    func testOpeningOwnSpiritDoesNotInventAChat() async {
        let service = SpiritChatOpenProbe(openResult: .missing)
        let model = SpiritChatViewModel(spiritID: service.spiritID.uuidString, peerName: "自己", remote: service)
        await model.load()
        let calls = await service.messageCalls
        XCTAssertEqual(calls, 0)
        XCTAssertTrue(model.missing)
        XCTAssertNil(model.threadID)
        XCTAssertTrue(model.messages.isEmpty)
        XCTAssertFalse(model.canCompose)
    }

    @MainActor
    func testExistingThreadFillsMessagesInSequenceOrder() async {
        let service = SpiritChatOpenProbe(openResult: .threaded)
        let model = SpiritChatViewModel(spiritID: service.spiritID.uuidString, peerName: "原名", remote: service)
        await model.load()
        XCTAssertEqual(model.messages.map(\.text), ["先", "后"])
        XCTAssertEqual(model.messages.map(\.seq), [1, 2])
        XCTAssertFalse(model.peerAvailable)
        XCTAssertFalse(model.canCompose)
        let calls = await service.messageCalls
        XCTAssertEqual(calls, 1)
    }

    func testTranscriptMarksAMinuteOnce() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let first = chatMessage(seq: 1, text: "先", createdAt: Date(timeIntervalSince1970: 1_700_000_000))
        let second = chatMessage(seq: 2, text: "后", createdAt: Date(timeIntervalSince1970: 1_700_000_020))
        let rows = SpiritChatTranscript.items([second, first], now: first.createdAt, calendar: calendar)
        XCTAssertEqual(rows, [
            .day("今天"),
            .time("22:13", id: first.id),
            .message(first),
            .message(second),
        ])
    }

    private func chatMessage(seq: Int, text: String, createdAt: Date) -> SpiritChatMessage {
        SpiritChatMessage(
            id: UUID(uuidString: "00000000-0000-4000-8000-00000000000\(seq)")!,
            seq: seq,
            mine: seq == 2,
            text: text,
            createdAt: createdAt
        )
    }

    @MainActor
    func testMessageListFailureDoesNotInventSamples() async {
        let service = SpiritChatListProbe()
        await service.failNext()
        let model = SpiritChatListViewModel(remote: service)
        await model.load()
        XCTAssertTrue(model.threads.isEmpty)
        XCTAssertTrue(model.failed)
        XCTAssertEqual(model.unreadTotal, 0)
    }

    private func listPage(unread: Int, unreadTotal: Int, text: String) -> SpiritChatListPage {
        SpiritChatListPage(
            items: [
                SpiritChatListItem(
                    threadID: UUID(uuidString: "00000000-0000-4000-8000-0000000000a4")!,
                    spiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000a6")!,
                    displayName: "小名",
                    avatarURL: "https://kelin.invalid/a.jpg",
                    peerAvailable: false,
                    text: text,
                    createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                    unread: unread
                ),
            ],
            unreadTotal: unreadTotal,
            hasMore: false,
            nextCursor: nil
        )
    }

    private func jsonObject(_ data: Data) throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

private actor SpiritChatListProbe: SpiritChatRemoteService {
    private var page = SpiritChatListPage(items: [], unreadTotal: 0, hasMore: false, nextCursor: nil)
    private var shouldFail = false

    func setPage(_ page: SpiritChatListPage) {
        self.page = page
        shouldFail = false
    }

    func failNext() {
        shouldFail = true
    }

    func list(cursor: String?) async throws -> SpiritChatListPage {
        if shouldFail {
            shouldFail = false
            throw CancellationError()
        }
        return page
    }

    func open(spiritID: UUID) async throws -> SpiritChatOpen {
        throw CancellationError()
    }

    func messages(threadID: UUID, cursor: String?) async throws -> SpiritChatMessagePage {
        throw CancellationError()
    }
}

private actor SpiritChatOpenProbe: SpiritChatRemoteService {
    enum OpenResult {
        case empty
        case missing
        case threaded
    }

    let spiritID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a6")!
    private let threadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a4")!
    private let openResult: OpenResult
    private(set) var messageCalls = 0

    init(openResult: OpenResult) {
        self.openResult = openResult
    }

    func list(cursor: String?) async throws -> SpiritChatListPage {
        throw CancellationError()
    }

    func open(spiritID: UUID) async throws -> SpiritChatOpen {
        switch openResult {
        case .empty:
            return SpiritChatOpen(
                threadID: nil,
                peerAvailable: true,
                displayName: "小名",
                avatarURL: nil,
                ownDisplayName: "雾生",
                ownAvatarURL: nil,
                messages: [],
                hasMore: false,
                nextCursor: nil
            )
        case .missing:
            throw AppError.notFound
        case .threaded:
            return SpiritChatOpen(
                threadID: threadID,
                peerAvailable: false,
                displayName: "小名",
                avatarURL: "https://kelin.invalid/peer.jpg",
                ownDisplayName: "雾生",
                ownAvatarURL: "https://kelin.invalid/own.jpg",
                messages: [
                    sampleMessage(seq: 2, text: "后"),
                    sampleMessage(seq: 1, text: "先"),
                ],
                hasMore: true,
                nextCursor: "older"
            )
        }
    }

    func messages(threadID: UUID, cursor: String?) async throws -> SpiritChatMessagePage {
        messageCalls += 1
        return SpiritChatMessagePage(
            items: [
                sampleMessage(seq: 2, text: "后"),
                sampleMessage(seq: 1, text: "先"),
            ],
            hasMore: false,
            nextCursor: nil
        )
    }

    private func sampleMessage(seq: Int, text: String) -> SpiritChatMessage {
        SpiritChatMessage(
            id: UUID(uuidString: "00000000-0000-4000-8000-00000000000\(seq)")!,
            seq: seq,
            mine: seq == 2,
            text: text,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }
}

final class SpiritChatSocketRulesTests: XCTestCase {
    func testSocketURLUsesTheHeaderAndNotATokenQuery() {
        let url = SpiritChatSocketEndpoint.url(baseURL: URL(string: "http://192.168.100.212:8000")!)
        XCTAssertEqual(url?.scheme, "ws")
        XCTAssertEqual(url?.path, "/api/v1/spirit-chats/stream")
        XCTAssertNil(url?.query)
        XCTAssertFalse(url?.absoluteString.contains("access_token") ?? true)
        XCTAssertEqual(SpiritChatSocketRules.pingText, "{\"type\":\"ping\"}")
    }

    func testCloseCodesRefreshOrStayQuiet() {
        XCTAssertEqual(
            SpiritChatSocketRules.command(closeCode: 1000, replacedBySelf: true),
            .ignoreClose
        )
        XCTAssertEqual(
            SpiritChatSocketRules.command(closeCode: 1000, replacedBySelf: false),
            .stop
        )
        XCTAssertEqual(
            SpiritChatSocketRules.command(closeCode: 4402, replacedBySelf: false),
            .refreshThenConnect
        )
        XCTAssertEqual(
            SpiritChatSocketRules.command(closeCode: 4403, replacedBySelf: false),
            .connect
        )
        XCTAssertEqual(SpiritChatSocketRules.command(httpStatus: 403), .refreshThenConnect)
    }

    func testUnknownServerEventDoesNotCloseTheSocket() {
        XCTAssertEqual(
            SpiritChatSocketFrame.eventType(in: "{\"type\":\"future.event\",\"data\":{}}"),
            "future.event"
        )
        XCTAssertTrue(SpiritChatSocketRules.keepsConnection(serverEventType: "future.event"))
        XCTAssertNil(SpiritChatSocketFrame.eventType(in: "not-json"))
        XCTAssertFalse(SpiritChatSocketRules.pingText.contains("Bearer"))
    }
}

final class SpiritChatSendRulesTests: XCTestCase {
    private let clientID = UUID(uuidString: "00000000-0000-4000-8000-0000000000b1")!
    private let messageID = UUID(uuidString: "00000000-0000-4000-8000-0000000000b2")!
    private let threadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000b3")!
    private let peerID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a6")!

    func testSendFrameUsesTheSameClientIDAndStopsPastFiveHundred() throws {
        let send = SpiritChatPendingSend(clientID: clientID, peerSpiritID: peerID, text: " 你好 ")
        let frame = try XCTUnwrap(SpiritChatSendRules.frame(for: send))
        let object = try JSONSerialization.jsonObject(with: Data(frame.utf8)) as? [String: Any]
        let data = object?["data"] as? [String: Any]
        XCTAssertEqual(object?["type"] as? String, "message.send")
        XCTAssertEqual(data?["client_id"] as? String, clientID.uuidString.lowercased())
        XCTAssertEqual(data?["peer_spirit_id"] as? String, peerID.uuidString.lowercased())
        XCTAssertEqual(data?["text"] as? String, "你好")
        XCTAssertFalse(frame.contains("Bearer"))
        XCTAssertFalse(frame.contains("access_token"))
        XCTAssertFalse(frame.contains("/api/v1/chat"))

        let tooLong = String(repeating: "字", count: 501)
        XCTAssertNil(
            SpiritChatSendRules.frame(
                for: SpiritChatPendingSend(clientID: clientID, peerSpiritID: peerID, text: tooLong)
            )
        )
        var queue = SpiritChatSendQueue()
        XCTAssertFalse(queue.stage(SpiritChatPendingSend(clientID: clientID, peerSpiritID: peerID, text: tooLong)))
        XCTAssertTrue(queue.pending.isEmpty)
    }

    func testReplayKeepsTheOriginalClientIDAndText() throws {
        let send = SpiritChatPendingSend(clientID: clientID, peerSpiritID: peerID, text: "你好")
        var queue = SpiritChatSendQueue()
        XCTAssertTrue(queue.stage(send))
        XCTAssertFalse(queue.stage(send))
        XCTAssertEqual(queue.pending.count, 1)

        let replay = try XCTUnwrap(queue.resolve(.rejected(clientID: clientID, code: "PROVIDER_TIMEOUT")))
        XCTAssertEqual(replay, send)
        XCTAssertEqual(queue.pending, [send])
        XCTAssertEqual(SpiritChatSendRules.frame(for: replay), SpiritChatSendRules.frame(for: send))

        XCTAssertNil(queue.resolve(.rejected(clientID: clientID, code: "IDEMPOTENCY_CONFLICT")))
        XCTAssertTrue(queue.pending.isEmpty)
    }

    @MainActor
    func testAckReplacesOneBubbleAndDropsARejectedOne() async throws {
        let service = SpiritChatOpenProbe(openResult: .empty)
        let model = SpiritChatViewModel(spiritID: peerID.uuidString, peerName: "原名", remote: service)
        await model.load()
        XCTAssertNil(model.stageOutgoing(String(repeating: "字", count: 501)))
        XCTAssertTrue(model.messages.isEmpty)

        let pending = try XCTUnwrap(model.stageOutgoing("你好"))
        XCTAssertEqual(model.messages.count, 1)
        XCTAssertEqual(model.messages[0].pendingClientID, pending.clientID)
        await model.load()
        XCTAssertEqual(model.messages.map(\.pendingClientID), [pending.clientID])

        let ack = try XCTUnwrap(SpiritChatSendRules.ack(from: successAck(clientID: pending.clientID, threadID: threadID)))
        XCTAssertNil(model.apply(ack))
        XCTAssertNil(model.apply(ack))
        XCTAssertEqual(model.messages.count, 1)
        XCTAssertEqual(model.messages[0].id, messageID)
        XCTAssertEqual(model.messages[0].seq, 1)
        XCTAssertNil(model.messages[0].pendingClientID)
        XCTAssertEqual(model.threadID, threadID)

        let rejected = try XCTUnwrap(model.stageOutgoing("不行"))
        let feedback = model.apply(.rejected(clientID: rejected.clientID, code: "MODERATION_REJECTED"))
        XCTAssertEqual(feedback?.draft, "不行")
        XCTAssertEqual(feedback?.notice, "这句话不能发")
        XCTAssertEqual(model.messages.map(\.id), [messageID])

        let retry = try XCTUnwrap(model.stageOutgoing("再试"))
        XCTAssertNil(model.apply(.rejected(clientID: retry.clientID, code: "DEPENDENCY_UNAVAILABLE")))
        XCTAssertEqual(model.messages.filter { $0.pendingClientID == retry.clientID }.count, 1)
        XCTAssertEqual(model.messages.filter(\.mine).count, 2)
    }

    @MainActor
    func testFirstAckInsertsThePeerAndANullThreadDoesNot() async throws {
        XCTAssertNil(SpiritChatSendRules.listItem(from: delivery(clientID: clientID, threadID: nil)))
        let service = SpiritChatListProbe()
        let list = SpiritChatListViewModel(remote: service)
        await list.load()
        let item = try XCTUnwrap(SpiritChatSendRules.listItem(from: delivery(clientID: clientID, threadID: threadID)))
        list.upsert(item)
        XCTAssertEqual(list.threads.map(\.name), ["小名"])
        XCTAssertEqual(list.threads.map(\.spiritID), [peerID.uuidString])
        XCTAssertEqual(list.unreadTotal, 0)
        await list.load()
        XCTAssertEqual(list.threads.map(\.id), [threadID.uuidString])

        await service.setPage(
            SpiritChatListPage(items: [item], unreadTotal: 0, hasMore: false, nextCursor: nil)
        )
        await list.load()
        XCTAssertEqual(list.threads.count, 1)
        XCTAssertEqual(list.threads[0].preview, "你好")
    }

    private func successAck(clientID: UUID, threadID: UUID?) -> String {
        let thread = threadID.map { "\"\($0.uuidString)\"" } ?? "null"
        return """
        {
          "type": "message.ack",
          "event_id": "\(clientID.uuidString)",
          "thread_id": \(thread),
          "data": {
            "message_id": "\(messageID.uuidString)",
            "seq": 1,
            "text": "你好",
            "created_at": "2026-11-10T08:00:00Z",
            "peer_spirit_id": "\(peerID.uuidString)",
            "display_name": "小名",
            "avatar_url": "https://kelin.invalid/spirit-avatar/default-1",
            "available": true
          }
        }
        """
    }

    private func delivery(clientID: UUID, threadID: UUID?) -> SpiritChatDelivery {
        SpiritChatDelivery(
            clientID: clientID,
            messageID: messageID,
            threadID: threadID,
            seq: 1,
            text: "你好",
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            peerSpiritID: peerID,
            displayName: "小名",
            avatarURL: "https://kelin.invalid/spirit-avatar/default-1",
            available: true
        )
    }
}

final class SpiritChatReadRulesTests: XCTestCase {
    private let threadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a4")!

    func testReadFrameUsesOnlyTheOpenThread() throws {
        let frame = try XCTUnwrap(SpiritChatReadRules.frame(threadID: threadID))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(frame.utf8)) as? [String: Any])
        let data = try XCTUnwrap(object["data"] as? [String: Any])
        XCTAssertEqual(object["type"] as? String, "thread.read")
        XCTAssertEqual(data["thread_id"] as? String, threadID.uuidString.lowercased())
        XCTAssertNil(data["client_id"])
        XCTAssertFalse(frame.contains("Bearer"))
        XCTAssertFalse(frame.contains("message.send"))

        var gate = SpiritChatReadGate()
        XCTAssertNil(gate.consumeSendOpportunity(socketOpen: true, isReconnect: false))
        gate.prepareShow(threadID: threadID)
        XCTAssertNil(gate.consumeSendOpportunity(socketOpen: false, isReconnect: false))
        XCTAssertEqual(gate.consumeSendOpportunity(socketOpen: true, isReconnect: false), threadID)
        XCTAssertNil(gate.consumeSendOpportunity(socketOpen: true, isReconnect: false))
        XCTAssertEqual(gate.consumeSendOpportunity(socketOpen: true, isReconnect: true), threadID)
        gate.hide()
        XCTAssertNil(gate.consumeSendOpportunity(socketOpen: true, isReconnect: true))
    }

    @MainActor
    func testThreadUpdatedClearsTheRowWithoutRemovingText() async {
        let service = SpiritChatListProbe()
        let model = SpiritChatListViewModel(remote: service)
        await service.setPage(page(unread: 4, unreadTotal: 8))
        await model.load()
        XCTAssertEqual(model.threads.map(\.unread), [4])
        XCTAssertEqual(model.threads.map(\.preview), ["夜里见"])
        XCTAssertEqual(model.unreadTotal, 8)

        let update = try XCTUnwrap(SpiritChatReadRules.update(from: updated(unread: 0, hidden: false)))
        model.applyRead(update)
        XCTAssertEqual(model.threads.map(\.unread), [0])
        XCTAssertEqual(model.threads.map(\.preview), ["夜里见"])
        XCTAssertEqual(model.threads.map(\.name), ["小名"])
        XCTAssertEqual(model.threads.count, 1)
        XCTAssertEqual(model.unreadTotal, 4)

        let missing = UUID(uuidString: "00000000-0000-4000-8000-0000000000b9")!
        model.applyRead(SpiritChatThreadReadUpdate(threadID: missing, unread: 0))
        XCTAssertEqual(model.threads.count, 1)

        XCTAssertNil(SpiritChatReadRules.update(from: updated(unread: 0, hidden: true)))
        XCTAssertNil(SpiritChatReadRules.update(from: #"{"type":"message.ack","event_id":"00000000-0000-4000-8000-0000000000b1","data":{"error":{"code":"NOT_FOUND"}}}"#))
        await model.load()
        XCTAssertEqual(model.threads.map(\.unread), [4])
        XCTAssertEqual(model.threads.map(\.preview), ["夜里见"])
        XCTAssertEqual(model.unreadTotal, 8)
    }

    private func page(unread: Int, unreadTotal: Int) -> SpiritChatListPage {
        SpiritChatListPage(
            items: [
                SpiritChatListItem(
                    threadID: threadID,
                    spiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000a6")!,
                    displayName: "小名",
                    avatarURL: nil,
                    peerAvailable: true,
                    text: "夜里见",
                    createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                    unread: unread
                ),
            ],
            unreadTotal: unreadTotal,
            hasMore: false,
            nextCursor: nil
        )
    }

    private func updated(unread: Int, hidden: Bool) -> String {
        """
        {
          "type": "thread.updated",
          "thread_id": "\(threadID.uuidString)",
          "data": {
            "peer_spirit_id": "00000000-0000-4000-8000-0000000000a6",
            "display_name": "新名字",
            "avatar_url": "https://kelin.invalid/new.jpg",
            "available": false,
            "text": "新的一句",
            "unread": \(unread),
            "hidden": \(hidden)
          }
        }
        """
    }
}

final class SpiritChatClearRulesTests: XCTestCase {
    private let threadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a4")!
    private let otherThreadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000b8")!
    private let firstClientID = UUID(uuidString: "00000000-0000-4000-8000-0000000000c1")!
    private let secondClientID = UUID(uuidString: "00000000-0000-4000-8000-0000000000c2")!

    func testClearWaitsForConfirmationAndReplaysTheFirstClientID() throws {
        XCTAssertNil(SpiritChatClearRules.pending(threadID: threadID, clientID: firstClientID, confirmed: false))
        let clear = try XCTUnwrap(SpiritChatClearRules.pending(threadID: threadID, clientID: firstClientID, confirmed: true))
        let frame = try XCTUnwrap(SpiritChatClearRules.frame(for: clear))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(frame.utf8)) as? [String: Any])
        let data = try XCTUnwrap(object["data"] as? [String: Any])
        XCTAssertEqual(object["type"] as? String, "thread.clear")
        XCTAssertEqual(data["client_id"] as? String, firstClientID.uuidString.lowercased())
        XCTAssertEqual(data["thread_id"] as? String, threadID.uuidString.lowercased())
        XCTAssertFalse(frame.contains("Bearer"))
        XCTAssertFalse(frame.contains("/api/v1/chat"))

        var queue = SpiritChatClearQueue()
        XCTAssertEqual(queue.stage(clear).clientID, firstClientID)
        let replay = queue.stage(SpiritChatPendingClear(clientID: secondClientID, threadID: threadID))
        XCTAssertEqual(replay.clientID, firstClientID)
        XCTAssertEqual(queue.pending.count, 1)
        XCTAssertEqual(SpiritChatClearRules.frame(for: replay), frame)
        XCTAssertEqual(queue.finish(threadID: threadID), [firstClientID])
        XCTAssertTrue(queue.pending.isEmpty)
        let next = SpiritChatPendingClear(clientID: secondClientID, threadID: threadID)
        XCTAssertEqual(queue.stage(next).clientID, secondClientID)
    }

    @MainActor
    func testHiddenRowLeavesHistoryUntilTheServerPageReturns() async {
        let listService = SpiritChatListProbe()
        let list = SpiritChatListViewModel(remote: listService)
        await listService.setPage(page())
        await list.load()
        XCTAssertEqual(list.threads.map(\.preview), ["夜里见", "另一场"])
        XCTAssertEqual(list.unreadTotal, 8)

        let chatService = SpiritChatOpenProbe(openResult: .threaded)
        let spiritID = await chatService.spiritID
        let chat = SpiritChatViewModel(spiritID: spiritID.uuidString, peerName: "原名", remote: chatService)
        await chat.load()
        XCTAssertEqual(chat.messages.map(\.text), ["先", "后"])

        guard case let .hidden(hiddenID)? = SpiritChatClearRules.visibility(from: hiddenFrame()) else {
            return XCTFail("expected a hidden update")
        }
        list.hide(hiddenID)
        XCTAssertEqual(list.threads.map(\.preview), ["另一场"])
        XCTAssertEqual(list.unreadTotal, 4)
        XCTAssertEqual(chat.messages.map(\.text), ["先", "后"])

        guard case let .revealed(reveal)? = SpiritChatClearRules.visibility(from: revealedFrame()) else {
            return XCTFail("expected the row to come back")
        }
        list.reveal(reveal)
        XCTAssertEqual(list.threads.map(\.preview), ["新的一句", "另一场"])
        XCTAssertEqual(list.threads.map(\.name), ["新名字", "另一只"])
        XCTAssertEqual(list.unreadTotal, 5)
        XCTAssertEqual(chat.messages.map(\.text), ["先", "后"])

        list.reveal(reveal)
        XCTAssertEqual(list.threads.count, 2)
        await listService.setPage(page(firstText: "新的一句"))
        await list.load()
        XCTAssertEqual(list.threads.map(\.preview), ["新的一句", "另一场"])
        XCTAssertEqual(list.threads.map(\.name), ["小名", "另一只"])
        XCTAssertEqual(chat.messages.map(\.text), ["先", "后"])
    }

    private func page(firstText: String = "夜里见") -> SpiritChatListPage {
        SpiritChatListPage(
            items: [
                SpiritChatListItem(
                    threadID: threadID,
                    spiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000a6")!,
                    displayName: "小名",
                    avatarURL: nil,
                    peerAvailable: true,
                    text: firstText,
                    createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                    unread: 4
                ),
                SpiritChatListItem(
                    threadID: otherThreadID,
                    spiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000a7")!,
                    displayName: "另一只",
                    avatarURL: nil,
                    peerAvailable: true,
                    text: "另一场",
                    createdAt: Date(timeIntervalSince1970: 1_700_000_100),
                    unread: 1
                ),
            ],
            unreadTotal: 8,
            hasMore: false,
            nextCursor: nil
        )
    }

    private func hiddenFrame() -> String {
        """
        {
          "type": "thread.updated",
          "thread_id": "\(threadID.uuidString)",
          "data": { "text": "", "unread": 0, "hidden": true }
        }
        """
    }

    private func revealedFrame() -> String {
        """
        {
          "type": "thread.updated",
          "thread_id": "\(threadID.uuidString)",
          "data": {
            "peer_spirit_id": "00000000-0000-4000-8000-0000000000a6",
            "display_name": "新名字",
            "text": "新的一句",
            "unread": 1,
            "hidden": false
          }
        }
        """
    }
}

final class SpiritChatProfileRulesTests: XCTestCase {
    private let threadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a4")!
    private let peerID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a6")!
    private let otherThreadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000b8")!

    @MainActor
    func testProfileUpdateKeepsThePeerAndDisablesSending() async throws {
        let listService = SpiritChatListProbe()
        let list = SpiritChatListViewModel(remote: listService)
        await listService.setPage(
            SpiritChatListPage(
                items: [
                    SpiritChatListItem(
                        threadID: threadID,
                        spiritID: peerID,
                        displayName: "小名",
                        avatarURL: "https://kelin.invalid/old.jpg",
                        peerAvailable: true,
                        text: "夜里见",
                        createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                        unread: 2
                    ),
                ],
                unreadTotal: 8,
                hasMore: false,
                nextCursor: nil
            )
        )
        await list.load()
        let update = try XCTUnwrap(SpiritChatProfileRules.update(from: profileFrame()))
        list.applyProfile(update)
        XCTAssertEqual(list.threads.map(\.name), ["新名字"])
        XCTAssertEqual(list.threads.map(\.spiritID), [peerID.uuidString])
        XCTAssertEqual(list.threads.map(\.avatarURL), ["https://kelin.invalid/new.jpg"])
        XCTAssertEqual(list.threads.map(\.available), [false])
        XCTAssertEqual(list.threads.map(\.preview), ["夜里见"])
        XCTAssertEqual(list.threads.map(\.unread), [2])
        XCTAssertEqual(list.unreadTotal, 8)
        XCTAssertFalse(list.threads.contains { $0.name == "我自己" })
        XCTAssertNil(
            SpiritChatProfileRules.update(
                from: #"{"type":"thread.updated","thread_id":"\#(threadID.uuidString)","data":{"hidden":true,"text":""}}"#
            )
        )

        let chatService = SpiritChatOpenProbe(openResult: .empty)
        let chat = SpiritChatViewModel(spiritID: peerID.uuidString, peerName: "旧名", remote: chatService)
        await chat.load()
        XCTAssertNotNil(chat.stageOutgoing("先"))
        XCTAssertNotNil(chat.stageOutgoing("后"))
        let before = chat.messages
        chat.apply(
            SpiritChatProfileUpdate(
                threadID: otherThreadID,
                peerSpiritID: UUID(uuidString: "00000000-0000-4000-8000-0000000000b9"),
                displayName: "别人",
                avatarURL: "https://kelin.invalid/other.jpg",
                includesAvatarURL: true,
                available: false,
                ownAvatarURL: nil,
                includesOwnAvatarURL: false,
                previewText: nil
            )
        )
        XCTAssertEqual(chat.peerName, "小名")
        XCTAssertEqual(chat.messages, before)
        chat.apply(update)
        XCTAssertEqual(chat.messages, before)
        XCTAssertEqual(chat.peerName, "新名字")
        XCTAssertEqual(chat.peerAvatarURL, "https://kelin.invalid/new.jpg")
        XCTAssertEqual(chat.ownAvatarURL, "https://kelin.invalid/own.jpg")
        XCTAssertFalse(chat.canCompose)
        XCTAssertNil(chat.stageOutgoing("不能发"))
        XCTAssertEqual(chat.messages.map(\.text), ["先", "后"])
    }

    private func profileFrame() -> String {
        """
        {
          "type": "thread.updated",
          "thread_id": "\(threadID.uuidString)",
          "data": {
            "peer_spirit_id": "\(peerID.uuidString)",
            "display_name": "新名字",
            "avatar_url": "https://kelin.invalid/new.jpg",
            "available": false,
            "text": "夜里见",
            "unread": 2,
            "hidden": false,
            "own_display_name": "我自己",
            "own_avatar_url": "https://kelin.invalid/own.jpg"
          }
        }
        """
    }
}

final class SpiritChatIncomingRulesTests: XCTestCase {
    private let threadID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a4")!
    private let messageID = UUID(uuidString: "00000000-0000-4000-8000-0000000000d1")!
    private let peerID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a6")!

    @MainActor
    func testCreatedMessageAppearsOnceWithoutAServerTime() async throws {
        let incoming = try XCTUnwrap(SpiritChatIncomingRules.created(from: createdFrame()))
        XCTAssertEqual(incoming.threadID, threadID)
        XCTAssertEqual(incoming.message.id, messageID)
        XCTAssertEqual(incoming.message.seq, 3)
        XCTAssertFalse(incoming.message.mine)
        XCTAssertEqual(incoming.message.text, "在吗")
        XCTAssertFalse(incoming.message.hasServerTime)
        XCTAssertNil(SpiritChatIncomingRules.created(from: #"{"type":"message.ack","data":{}}"#))

        let listService = SpiritChatListProbe()
        let list = SpiritChatListViewModel(remote: listService)
        await listService.setPage(
            SpiritChatListPage(
                items: [
                    SpiritChatListItem(
                        threadID: threadID,
                        spiritID: peerID,
                        displayName: "小名",
                        avatarURL: nil,
                        peerAvailable: true,
                        text: "夜里见",
                        createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                        unread: 1
                    ),
                ],
                unreadTotal: 4,
                hasMore: false,
                nextCursor: nil
            )
        )
        await list.load()
        list.noteIncoming(incoming)
        list.noteIncoming(incoming)
        XCTAssertEqual(list.threads.map(\.name), ["小名"])
        XCTAssertEqual(list.threads.map(\.preview), ["在吗"])
        XCTAssertEqual(list.threads.count, 1)
        let other = SpiritChatIncomingMessage(
            threadID: UUID(uuidString: "00000000-0000-4000-8000-0000000000b8")!,
            message: incoming.message
        )
        list.noteIncoming(other)
        XCTAssertEqual(list.threads.count, 1)

        let chatService = SpiritChatOpenProbe(openResult: .threaded)
        let spiritID = await chatService.spiritID
        let chat = SpiritChatViewModel(spiritID: spiritID.uuidString, peerName: "小名", remote: chatService)
        await chat.load()
        let before = chat.messages.map(\.text)
        chat.appendIncoming(other)
        XCTAssertEqual(chat.messages.map(\.text), before)
        chat.appendIncoming(incoming)
        chat.appendIncoming(incoming)
        XCTAssertEqual(chat.messages.map(\.text), before + ["在吗"])
        XCTAssertEqual(chat.messages.last?.mine, false)
        XCTAssertEqual(chat.messages.last?.hasServerTime, false)
        await chat.load()
        XCTAssertEqual(chat.messages.map(\.text), before + ["在吗"])
    }

    private func createdFrame() -> String {
        """
        {
          "type": "message.created",
          "thread_id": "\(threadID.uuidString)",
          "data": {
            "message_id": "\(messageID.uuidString)",
            "seq": 3,
            "text": "在吗",
            "mine": false
          }
        }
        """
    }
}
