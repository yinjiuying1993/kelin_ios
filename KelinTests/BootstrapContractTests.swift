import XCTest
@testable import Kelin

final class BootstrapContractTests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testNewUserFixtureDecodesExplicitNullSpiritAndRoom() throws {
        let snapshot = try mapEnvelope(BootstrapDraftFixtures.newUserEnvelope)

        XCTAssertNil(snapshot.spirit)
        XCTAssertNil(snapshot.room)
        XCTAssertFalse(snapshot.onboarding.required)
        XCTAssertEqual(snapshot.onboarding.step, 0)
        XCTAssertEqual(snapshot.onboarding.totalSteps, 0)
        XCTAssertEqual(snapshot.snapshotVersion, 0)
    }

    func testCreatedRoomFixtureDecodesHatchedSpiritWithoutOnboarding() throws {
        let envelope: APIEnvelope<BootstrapDataDTO> = try decode(BootstrapDraftFixtures.createdRoomEnvelope)
        XCTAssertNotNil(envelope.data?.spirit?.hatchedAt)
        let snapshot = try BootstrapMapper.map(envelope)

        XCTAssertEqual(snapshot.spirit?.egg, .warm)
        XCTAssertEqual(snapshot.spirit?.stage, .whelp)
        XCTAssertEqual(snapshot.spirit?.status, .home)
        XCTAssertEqual(snapshot.room?.stageImageKey, "whelp_image")
        XCTAssertEqual(snapshot.room?.status, .home)
        XCTAssertFalse(snapshot.onboarding.required)
        XCTAssertEqual(snapshot.onboarding.totalSteps, 0)
        XCTAssertFalse(BootstrapDraftFixtures.createdRoomEnvelope.contains("\"onboarding\""))
        XCTAssertEqual(snapshot.snapshotVersion, 12)
    }

    func testFullUserFixtureDecodesCompletedOnboardingAndRoomLayers() throws {
        let envelope: APIEnvelope<BootstrapDataDTO> = try decode(BootstrapDraftFixtures.fullUserEnvelope)
        XCTAssertNotNil(envelope.data?.spirit?.hatchedAt)
        let snapshot = try BootstrapMapper.map(envelope)

        XCTAssertEqual(snapshot.spirit?.name, "雾生")
        XCTAssertEqual(snapshot.spirit?.stage, .formed)
        XCTAssertFalse(snapshot.onboarding.required)
        XCTAssertEqual(snapshot.onboarding.totalSteps, 0)
        XCTAssertNil(snapshot.onboarding.completedAt)
        XCTAssertEqual(snapshot.latestMemories.first?.type, "preference")
        XCTAssertEqual(snapshot.room?.stageImageKey, "formed_image")
        XCTAssertEqual(snapshot.room?.textStatus, "在家")
        XCTAssertEqual(snapshot.quotas.count, 2)
        XCTAssertEqual(snapshot.snapshotVersion, 184)
    }

    func testMissingOnboardingDecodesAsNotRequired() throws {
        let snapshot = try mapEnvelope(BootstrapDraftFixtures.missingRequiredFieldEnvelope)

        XCTAssertNil(snapshot.spirit)
        XCTAssertFalse(snapshot.onboarding.required)
        XCTAssertEqual(snapshot.onboarding.step, 0)
    }

    func testCurrentRoomPublicDecodesWithoutWeather() throws {
        let snapshot = try mapEnvelope(BootstrapDraftFixtures.currentRoomPublicEnvelope)

        XCTAssertEqual(snapshot.room?.stageImageKey, "whelp_image")
        XCTAssertEqual(snapshot.room?.letterKey, "lost_recall")
        XCTAssertEqual(snapshot.room?.textStatus, "home")
        XCTAssertEqual(snapshot.room?.status, .home)
        XCTAssertFalse(snapshot.onboarding.required)
        XCTAssertTrue(snapshot.featureFlags.remoteSearch)
    }

    func testLiveSpiritPublicBootstrapDecodesWithoutLegacyFields() throws {
        let snapshot = try mapEnvelope(BootstrapDraftFixtures.liveSpiritPublicEnvelope)

        XCTAssertEqual(snapshot.spirit?.name, "未名")
        XCTAssertEqual(snapshot.spirit?.egg, .warm)
        XCTAssertEqual(snapshot.spirit?.version, 1)
        XCTAssertEqual(snapshot.spirit?.createdAt, snapshot.spirit?.updatedAt)
        XCTAssertEqual(snapshot.room?.stageImageKey, "whelp_image")
        XCTAssertEqual(snapshot.room?.status, .home)
        XCTAssertEqual(snapshot.onboarding.step, 0)
        XCTAssertEqual(snapshot.onboarding.totalSteps, 0)
        XCTAssertEqual(snapshot.schemaVersion, 2)
        XCTAssertNotNil(snapshot.serverTime)
    }

    func testUnknownRoomStatusFailsDecoding() {
        let json = BootstrapDraftFixtures.currentRoomPublicEnvelope
            .replacingOccurrences(of: "\"status\": \"home\"", with: "\"status\": \"sleeping\"")

        XCTAssertThrowsError(try decode(json) as APIEnvelope<BootstrapDataDTO>)
    }

    func testUnknownSpiritStageFailsMapping() throws {
        let json = BootstrapDraftFixtures.createdRoomEnvelope
            .replacingOccurrences(of: "\"stage\": \"whelp\"", with: "\"stage\": \"elder\"")
        let envelope: APIEnvelope<BootstrapDataDTO> = try decode(json)

        XCTAssertThrowsError(try BootstrapMapper.map(envelope)) { error in
            XCTAssertEqual(error as? AppError, .decoding)
        }
    }

    func testSpiritWithoutRoomFailsMapping() throws {
        let json = BootstrapDraftFixtures.createdRoomEnvelope.replacingOccurrences(
            of: #""room"\s*:\s*\{[^}]*\}"#,
            with: "\"room\": null",
            options: .regularExpression
        )
        let envelope: APIEnvelope<BootstrapDataDTO> = try decode(json)
        XCTAssertNil(envelope.data?.room)

        XCTAssertThrowsError(try BootstrapMapper.map(envelope)) { error in
            XCTAssertEqual(error as? AppError, .decoding)
        }
    }

    func testBrokenMemoryDoesNotDecodeAsEmptyRoom() {
        let json = BootstrapDraftFixtures.fullUserEnvelope
            .replacingOccurrences(
                of: "\"id\": \"50000000-0000-4000-8000-000000000001\"",
                with: "\"id\": \"not-a-uuid\""
            )

        XCTAssertThrowsError(try decode(json) as APIEnvelope<BootstrapDataDTO>)
    }

    func testUnknownMemoryStatusFailsMapping() throws {
        let json = BootstrapDraftFixtures.fullUserEnvelope
            .replacingOccurrences(of: "\"status\": \"active\"", with: "\"status\": \"speech\"")
        let envelope: APIEnvelope<BootstrapDataDTO> = try decode(json)

        XCTAssertThrowsError(try BootstrapMapper.map(envelope)) { error in
            XCTAssertEqual(error as? AppError, .decoding)
        }
    }

    func testS8MainPathFixturesDecodeWithoutV0SHAOrFiveRoundIntro() throws {
        XCTAssertEqual(
            V1ContractLock.handoffDocumentSHA256,
            "d688d428886a79e3f1d6b50a2ccf332191643ba497863412e7f2a7c35d6d0c7e"
        )
        XCTAssertNotEqual(V1ContractLock.handoffDocumentSHA256, V1ContractLock.v0OpenAPISHA256)
        XCTAssertNotEqual(V1ContractLock.handoffDocumentSHA256, V1ContractLock.fetchedOpenAPISHA256)
        XCTAssertEqual(V1ContractLock.v0OpenAPISHA256, P16P20ContractManifest.liveOpenAPISHA256)

        let room = try mapEnvelope(BootstrapDraftFixtures.createdRoomEnvelope)
        XCTAssertEqual(room.spirit?.status, .home)
        XCTAssertEqual(room.onboarding.totalSteps, 0)
        XCTAssertFalse(room.onboarding.required)

        let chat: APIEnvelope<ChatMutationResultDTO> = try decode(ChatDraftFixtures.ordinarySuccessEnvelope)
        XCTAssertEqual(chat.data?.resource.type, "chat_turn")
        XCTAssertEqual(chat.data?.resource.shouldExtract, false)
        XCTAssertNil(chat.data?.patch.onboarding)

        let memory = try mapEnvelope(BootstrapDraftFixtures.fullUserEnvelope)
        XCTAssertEqual(memory.latestMemories.first?.type, "preference")
        XCTAssertFalse(memory.latestMemories.contains { $0.type == "sight" })

        let recallJSON = """
        {"ok":true,"data":{"patch":{"snapshot_version":13}},"request_id":"req","server_time":"2026-09-11T09:00:00Z"}
        """
        let recall = try decode(recallJSON) as RecallResultDTO
        XCTAssertEqual(recall.patch.snapshotVersion, 13)
        XCTAssertNil(recall.quotas)

        let fixtures = [
            BootstrapDraftFixtures.createdRoomEnvelope,
            BootstrapDraftFixtures.fullUserEnvelope,
            ChatDraftFixtures.ordinarySuccessEnvelope,
            recallJSON,
        ]
        for fixture in fixtures {
            XCTAssertFalse(fixture.contains(V1ContractLock.v0OpenAPISHA256))
            XCTAssertFalse(fixture.contains("\"onboarding\""))
            XCTAssertFalse(fixture.contains("五句"))
        }
    }

    func testFixtureLockMatchesFetchedOpenAPI() {
        XCTAssertEqual(V1ContractLock.fetchedOpenAPISHA256.count, 64)
        XCTAssertEqual(
            V1ContractLock.fetchedOpenAPISHA256,
            "4dabb779f4ba0c63a824112f1e86384a8c98036dffd4b11db9181c2566503068"
        )
        XCTAssertNotEqual(
            V1ContractLock.fetchedOpenAPISHA256,
            V1ContractLock.handoffDocumentSHA256
        )
        for fixture in [
            BootstrapDraftFixtures.newUserEnvelope,
            BootstrapDraftFixtures.createdRoomEnvelope,
            BootstrapDraftFixtures.fullUserEnvelope,
        ] {
            XCTAssertFalse(fixture.contains("\"onboarding\""))
            XCTAssertFalse(fixture.contains("\"user_id\""))
            XCTAssertFalse(fixture.contains("scholar_marks"))
            XCTAssertFalse(fixture.contains("\"weather\""))
        }
    }

    func testMutationEnvelopeDecodesEventsAndRejectsNotificationActions() throws {
        let json = """
        {
          "resource": {"type": "spirit", "id": "00000000-0000-0000-0000-000000000101", "version": 2},
          "patch": {"snapshot_version": 2},
          "quotas": [{"capability": "chat", "used": 1, "limit": 100, "reset_at": "2026-10-13T00:00:00Z"}],
          "events": [{
            "id": "00000000-0000-0000-0000-000000000301",
            "type": "spirit.updated",
            "occurred_at": "2026-10-12T04:00:00Z"
          }]
        }
        """
        let decoded = try decode(json) as MutationResultDTO
        XCTAssertEqual(decoded.events.count, 1)
        XCTAssertEqual(decoded.quotas?.count, 1)
        let withActions = json.replacingOccurrences(
            of: "\"events\":",
            with: "\"notification_actions\": [], \"events\":"
        )
        XCTAssertThrowsError(try decode(withActions) as MutationResultDTO)
    }

    func testParsesMicrosecondOffsetTimestamps() {
        XCTAssertNotNil(APIDecoding.parseDate("2026-09-09T10:27:00.123456+00:00"))
        XCTAssertNotNil(APIDecoding.parseDate("2026-09-09T10:27:00.123456Z"))
        XCTAssertNotNil(APIDecoding.parseDate("2026-09-09T10:27:00+00:00"))
        XCTAssertNotNil(APIDecoding.parseDate("2026-09-09T10:27:00Z"))
    }

    func testServerTimeComesFromEnvelope() throws {
        let snapshot = try mapEnvelope(BootstrapDraftFixtures.fullUserEnvelope)

        XCTAssertEqual(
            snapshot.serverTime,
            ISO8601DateFormatter().date(from: "2026-09-07T03:46:00Z")
        )
    }

    private func mapEnvelope(_ json: String) throws -> BootstrapSnapshot {
        let envelope: APIEnvelope<BootstrapDataDTO> = try decode(json)
        return try BootstrapMapper.map(envelope)
    }

    private func decode<T: Decodable>(_ json: String) throws -> T {
        try decoder.decode(T.self, from: Data(json.utf8))
    }
}
