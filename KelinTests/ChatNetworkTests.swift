import XCTest
@testable import Kelin

final class ChatNetworkTests: XCTestCase {
    func testOrdinaryChatRequestIsNotOnboarding() throws {
        let context = ChatSendContext(
            timezone: "Asia/Shanghai",
            localHour: 23,
            weather: "rain",
            city: "上海"
        )
        let request = ChatMapper.makeRequest(
            clientMessageID: UUID(uuidString: "20000000-0000-4000-8000-000000000001")!,
            content: "亮着。今天还下雨了。",
            context: context
        )

        let body = try APIDecoding.encodeBody(request)
        let json = try XCTUnwrap(String(data: body, encoding: .utf8))
        XCTAssertFalse(json.contains("onboarding"))
        XCTAssertFalse(json.contains("sight"))
        XCTAssertEqual(request.source, "text")
        let voice = ChatMapper.makeRequest(
            clientMessageID: UUID(uuidString: "20000000-0000-4000-8000-000000000002")!,
            content: "亮着。今天还下雨了。",
            context: context,
            source: "voice"
        )
        XCTAssertEqual(voice.source, "voice")
        XCTAssertNotEqual(voice.clientMessageID, request.clientMessageID)
        XCTAssertEqual(request.context.weather, "rain")
        XCTAssertEqual(request.context.city, "上海")
        XCTAssertEqual(request.context.localHour, 23)
    }

    func testMapChatTurnResultReadsWindowAndStubFlag() throws {
        let envelope = try APIDecoding.makeJSONDecoder().decode(
            APIEnvelope<ChatMutationResultDTO>.self,
            from: Data(ChatDraftFixtures.ordinarySuccessEnvelope.utf8)
        )
        let result = try ChatMapper.mapChatTurnResult(
            try XCTUnwrap(envelope.data),
            serverTime: envelope.serverTime
        )

        XCTAssertEqual(result.conversationWindowID.uuidString, "40000000-0000-4000-8000-000000000001")
        XCTAssertFalse(result.shouldExtract)
        XCTAssertTrue(result.usesStubProvider)
        XCTAssertEqual(result.patch.snapshotVersion, 8)
        XCTAssertNil(result.patch.room)
        XCTAssertNil(result.patch.quotas)
        XCTAssertEqual(result.spiritMessage.content, "雨下得大的时候，屋檐下会很安静。")
        XCTAssertNil(result.speechAudio)
    }

    func testMissingSpeechAudioKeyMapsToNilLikeHatchText() throws {
        let json = """
        {
          "ok": true,
          "data": {
            "resource": {
              "type": "chat_turn",
              "generation_source": "stub",
              "user_message": {
                "id": "10000000-0000-4000-8000-000000000001",
                "content": "亮着。"
              },
              "spirit_message": {
                "id": "10000000-0000-4000-8000-000000000002",
                "content": "嗯。"
              },
              "conversation_window_id": "40000000-0000-4000-8000-000000000001",
              "should_extract": false,
              "usage": { "input_units": 1, "output_units": 1 }
            },
            "patch": {
              "snapshot_version": 8,
              "spirit": null,
              "room": null,
              "onboarding": null
            }
          },
          "error": null,
          "request_id": "fixture-chat-missing-speech",
          "server_time": "2026-09-10T08:00:02Z"
        }
        """

        let envelope = try APIDecoding.makeJSONDecoder().decode(
            APIEnvelope<ChatMutationResultDTO>.self,
            from: Data(json.utf8)
        )
        let result = try ChatMapper.mapChatTurnResult(
            try XCTUnwrap(envelope.data),
            serverTime: envelope.serverTime
        )

        XCTAssertEqual(result.spiritMessage.content, "嗯。")
        XCTAssertNil(result.speechAudio)
    }

    func testVoiceChatMapsSpeechAudioAndRewritesHost() throws {
        let envelope = try APIDecoding.makeJSONDecoder().decode(
            APIEnvelope<ChatMutationResultDTO>.self,
            from: Data(ChatDraftFixtures.voiceSuccessEnvelope.utf8)
        )
        let result = try ChatMapper.mapChatTurnResult(
            try XCTUnwrap(envelope.data),
            serverTime: envelope.serverTime,
            apiBaseURL: URL(string: "http://192.168.100.212:8000")!
        )

        let audio = try XCTUnwrap(result.speechAudio)
        XCTAssertEqual(audio.mime, "audio/mp4")
        XCTAssertEqual(audio.durationMs, 1820)
        XCTAssertEqual(result.spiritMessage.speechDurationMs, 1820)
        XCTAssertEqual(audio.playbackURL.host, "192.168.100.212")
        XCTAssertEqual(audio.playbackURL.port, 8000)
        XCTAssertEqual(audio.playbackURL.scheme, "http")
        XCTAssertTrue(audio.playbackURL.path.contains("/object/kelin-tts/"))
        XCTAssertEqual(audio.playbackURL.query?.contains("exp="), true)
        XCTAssertEqual(audio.playbackURL.query?.contains("sig="), true)
        XCTAssertNotEqual(audio.playbackURL.host, "kelin.invalid")
        XCTAssertEqual(result.patch.quotas?.first(where: { $0.capability == .tts })?.used, 1)
        XCTAssertNil(result.patch.room)
    }

    func testAPIChatServiceUsesPostedChatPath() async throws {
        let client = MockAPIClient()
        await client.setResponse(
            MockAPIResponse(data: Data(ChatDraftFixtures.ordinarySuccessEnvelope.utf8), statusCode: 200),
            forPath: "/chat"
        )

        let service = APIChatService(
            client: client,
            apiBaseURL: URL(string: "http://192.168.100.212:8000")!
        )
        let result = try await service.sendMessage(
            clientMessageID: UUID(uuidString: "20000000-0000-4000-8000-000000000001")!,
            content: "亮着。今天还下雨了。",
            context: ChatSendContext.make(weather: "cloudy"),
            source: .text,
            overlay: .empty
        )

        let paths = await client.requestedPaths
        XCTAssertEqual(paths, ["/chat"])
        XCTAssertEqual(result.userMessage.status, .accepted)
        XCTAssertEqual(result.spiritMessage.status, .generated)
    }

    func testAPIChatServicePropagatesTimeoutWithoutInventingReply() async throws {
        let client = MockAPIClient()
        await client.setError(.timedOut, forPath: "/chat")

        let service = APIChatService(
            client: client,
            apiBaseURL: URL(string: "http://192.168.100.212:8000")!
        )
        do {
            _ = try await service.sendMessage(
                clientMessageID: UUID(uuidString: "20000000-0000-4000-8000-000000000002")!,
                content: "超时测试",
                context: ChatSendContext.make(weather: nil),
                source: .text,
                overlay: .empty
            )
            XCTFail("Expected timeout")
        } catch let error as AppError {
            XCTAssertEqual(error, .timedOut)
        }
    }
}
