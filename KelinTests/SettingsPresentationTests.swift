import XCTest
@testable import Kelin

final class SettingsPresentationTests: XCTestCase {
    func testCopyAndCanvasTokensMatchS11() {
        XCTAssertEqual(SettingsPresentationRules.screenTitle(), "设置")
        XCTAssertEqual(SettingsPresentationRules.spiritGroupTitle(), "精灵")
        XCTAssertEqual(SettingsPresentationRules.companionGroupTitle(), "陪伴")
        XCTAssertEqual(SettingsPresentationRules.socialGroupTitle(), "社交")
        XCTAssertEqual(SettingsPresentationRules.dataGroupTitle(), "数据")
        XCTAssertEqual(SettingsPresentationRules.aboutGroupTitle(), "关于")
        XCTAssertEqual(SettingsPresentationRules.renameTitle(), "改名")
        XCTAssertEqual(SettingsPresentationRules.ttsTitle(), "自动语音播报")
        XCTAssertEqual(SettingsPresentationRules.locationWeatherTitle(), "定位天气")
        XCTAssertEqual(SettingsPresentationRules.remoteSearchTitle(), "联网查询")
        XCTAssertEqual(SettingsPresentationRules.visitTitle(), "允许来访")
        XCTAssertEqual(SettingsPresentationRules.friendsTitle(), "好友管理")
        XCTAssertEqual(SettingsPresentationRules.memoryCenterTitle(), "记忆中心")
        XCTAssertEqual(SettingsPresentationRules.clearAllTitle(), "清除全部记忆")
        XCTAssertEqual(SettingsPresentationRules.deleteAccountTitle(), "注销数据")
        XCTAssertEqual(SettingsPresentationRules.feedbackTitle(), "意见箱")
        XCTAssertEqual(SettingsPresentationRules.userAgreementTitle(), "用户协议")
        XCTAssertEqual(SettingsPresentationRules.privacyPolicyTitle(), "隐私政策")
        XCTAssertEqual(SettingsPresentationRules.feedbackUnavailable(), "意见箱还没开通")
        XCTAssertEqual(ConsentDocuments.currentVersion, "2026-11-12")
        XCTAssertEqual(SettingsPresentationRules.versionTitle(), "当前版本")
        XCTAssertEqual(SettingsPresentationRules.footerCopy(), "相处，会在身上留下痕迹")
        XCTAssertEqual(SettingsPresentationRules.draftVersion, "V0.9.4")
        XCTAssertEqual(
            SettingsPresentationRules.displaySpiritID(SettingsDraftFixtures.sampleSpiritID),
            "KL-8f2c…4e91"
        )
        XCTAssertEqual(SettingsPresentationRules.confirmTitle(for: .clearAllMemories), "清除所有记忆？")
        XCTAssertEqual(
            SettingsPresentationRules.confirmMessage(for: .clearAllMemories),
            "偏好、知识、情绪和关系都会消失。阶段外形还在。"
        )
        XCTAssertEqual(SettingsPresentationRules.confirmAction(for: .clearAllMemories), "全部清除")
        XCTAssertEqual(SettingsPresentationRules.confirmTitle(for: .deleteAccount), "删除这只灵？")
        XCTAssertEqual(SettingsPresentationRules.confirmMessage(for: .deleteAccount), "所有记忆、消息和关系都会被删除。")
        XCTAssertEqual(SettingsPresentationRules.confirmAction(for: .deleteAccount), "删除数据")
    }

    func testNameValidationRejectsBlank() throws {
        XCTAssertEqual(try SettingsPresentationRules.validateName(" 雾生 "), "雾生")
        XCTAssertThrowsError(try SettingsPresentationRules.validateName("   "))
        XCTAssertThrowsError(try SettingsPresentationRules.validateName(String(repeating: "雾", count: 21)))
    }

    @MainActor
    func testLocalTogglesNeverEnableRemoteSettings() {
        let model = SettingsViewModel(
            spiritName: "雾生",
            spiritID: SettingsDraftFixtures.sampleSpiritID,
            inviteCode: "ABCD2345",
            preferences: SettingsDraftFixtures.defaultPreferences,
            friendCount: 2,
            isOffline: false
        )
        XCTAssertFalse(model.usesRemoteSettingsAPI)
        XCTAssertFalse(model.ttsOn)

        model.setTTSOn(true)
        XCTAssertTrue(model.ttsOn)
        XCTAssertEqual(model.bannerMessage, "设置接口尚未开通，这一页先按稿展示")
        XCTAssertFalse(model.usesRemoteSettingsAPI)
    }

    @MainActor
    func testDeniedSystemPermissionDoesNotAppearAvailable() {
        let model = SettingsViewModel(
            spiritName: "雾生",
            spiritID: SettingsDraftFixtures.sampleSpiritID,
            inviteCode: "ABCD2345",
            preferences: SettingsDraftFixtures.defaultPreferences,
            friendCount: 2,
            isOffline: false,
            locationPermissionDenied: true
        )
        XCTAssertFalse(model.effectiveLocationWeatherOn)

        model.setLocationWeatherOn(true)
        XCTAssertEqual(model.pendingPermission, .location)
        XCTAssertFalse(model.effectiveLocationWeatherOn)
    }

    @MainActor
    func testDangerConfirmStaysLocalAndDoesNotClear() async {
        let model = SettingsViewModel(
            spiritName: "雾生",
            spiritID: SettingsDraftFixtures.sampleSpiritID,
            inviteCode: "ABCD2345",
            preferences: SettingsDraftFixtures.defaultPreferences,
            friendCount: 2,
            isOffline: false
        )
        model.pendingDanger = .clearAllMemories
        model.confirmDanger()
        XCTAssertNil(model.pendingDanger)
        await model.performConfirmedDanger(.clearAllMemories)
        XCTAssertEqual(model.bannerMessage, "设置接口尚未开通，记忆不会从这一页清除")

        model.pendingDanger = .deleteAccount
        model.confirmDanger()
        await model.performConfirmedDanger(.deleteAccount)
        XCTAssertEqual(model.bannerMessage, "注销接口尚未开通，本地数据不会被清除")
        XCTAssertFalse(model.usesRemoteSettingsAPI)
    }
}

@MainActor
final class SettingsClearMemoryTests: XCTestCase {
    func testOfflineClearDoesNotSendOrResetStage() async throws {
        let session = try formedSession()
        let stage = try XCTUnwrap(session.snapshot?.spirit?.stage)
        let image = try XCTUnwrap(session.snapshot?.room?.stageImageKey)
        let model = settingsModel(session: session, isOffline: true, memoryService: MockMemoryService())

        await model.performConfirmedDanger(.clearAllMemories)

        XCTAssertEqual(model.bannerMessage, ErrorCopy.app(.networkUnavailable).message)
        XCTAssertEqual(session.snapshot?.spirit?.stage, stage)
        XCTAssertEqual(session.snapshot?.room?.stageImageKey, image)
        XCTAssertEqual(session.snapshot?.latestMemories.map(\.id), [MemoryDraftFixtures.preference.id])
        XCTAssertEqual(session.memoryClearCount, 0)
    }

    func testOnlineClearDropsPrivateMemoriesAndKeepsStage() async throws {
        let session = try formedSession()
        let model = settingsModel(session: session, isOffline: false, memoryService: MockMemoryService())

        await model.performConfirmedDanger(.clearAllMemories)

        XCTAssertNil(model.bannerMessage)
        XCTAssertEqual(session.snapshot?.latestMemories, [])
        XCTAssertEqual(session.snapshot?.spirit?.stage, .formed)
        XCTAssertEqual(session.snapshot?.room?.stageImageKey, "formed_image")
        XCTAssertEqual(session.memoryClearCount, 1)
    }

    private func settingsModel(
        session: SessionStore,
        isOffline: Bool,
        memoryService: any MemoryServiceProtocol
    ) -> SettingsViewModel {
        let spirit = session.snapshot?.spirit
        return SettingsViewModel(
            spiritName: spirit?.name ?? "雾生",
            spiritID: spirit?.id ?? SettingsDraftFixtures.sampleSpiritID,
            inviteCode: spirit?.inviteCode ?? "ABCD2345",
            preferences: spirit?.preferences ?? SettingsDraftFixtures.defaultPreferences,
            friendCount: 0,
            isOffline: isOffline,
            memoryService: memoryService,
            onPatch: { patch in
                try? session.apply(patch)
            }
        )
    }

    private func formedSession() throws -> SessionStore {
        let envelope: APIEnvelope<BootstrapDataDTO> = try APIDecoding.makeJSONDecoder().decode(
            APIEnvelope<BootstrapDataDTO>.self,
            from: Data(BootstrapDraftFixtures.onboardingUserEnvelope.utf8)
        )
        var snapshot = try BootstrapMapper.map(try XCTUnwrap(envelope.data), serverTime: envelope.serverTime)
        var spirit = try XCTUnwrap(snapshot.spirit)
        spirit.stage = .formed
        let room = RoomSnapshot(
            stageImageKey: "formed_image",
            letterKey: snapshot.room?.letterKey,
            textStatus: snapshot.room?.textStatus ?? "",
            status: snapshot.room?.status ?? .home
        )
        snapshot = BootstrapSnapshot(
            schemaVersion: snapshot.schemaVersion,
            snapshotVersion: 1,
            apiVersion: snapshot.apiVersion,
            spirit: spirit,
            room: room,
            onboarding: snapshot.onboarding,
            latestMemories: [MemoryDraftFixtures.preference],
            unreadPostcards: snapshot.unreadPostcards,
            quotas: snapshot.quotas,
            featureFlags: snapshot.featureFlags,
            serverTime: snapshot.serverTime
        )
        let session = SessionStore()
        session.replace(with: snapshot)
        return session
    }
}

final class FeedbackSubmissionTests: XCTestCase {
    func testResultDecodesIDOnly() throws {
        let data = Data(#"{"id":"11111111-1111-1111-1111-111111111111"}"#.utf8)
        let dto = try JSONDecoder().decode(FeedbackSubmitResultDTO.self, from: data)
        XCTAssertEqual(dto.id, UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
    }

    func testResultRejectsUnknownKeys() {
        let data = Data(#"{"id":"11111111-1111-1111-1111-111111111111","slug":"x"}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(FeedbackSubmitResultDTO.self, from: data))
    }

    func testRequestEncodesOnlyClientIDAndText() throws {
        let dto = FeedbackSubmitRequestDTO(
            clientID: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            text: "你好"
        )
        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: try APIDecoding.encodeBody(dto)) as? [String: String]
        )
        XCTAssertEqual(Set(object.keys), ["client_id", "text"])
        XCTAssertEqual(object["client_id"]?.lowercased(), "22222222-2222-2222-2222-222222222222")
        XCTAssertEqual(object["text"], "你好")
    }

    func testClientIDStaysOrRotatesByResult() {
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .idempotencyConflict, textChanged: false),
            .rotate
        )
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .moderationRejected, textChanged: true),
            .rotate
        )
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .moderationRejected, textChanged: false),
            .reuse
        )
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .invalidInput(craftFieldKey: nil), textChanged: true),
            .reuse
        )
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .rateLimited, textChanged: true),
            .reuse
        )
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .networkUnavailable, textChanged: false),
            .reuse
        )
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .timedOut, textChanged: false),
            .reuse
        )
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .idempotencyInProgress, textChanged: false),
            .reuse
        )
        XCTAssertEqual(
            FeedbackSubmissionRules.clientIDDecision(after: .unauthenticated, textChanged: false),
            .reuse
        )
    }

    func testLengthUsesUnicodeScalars() {
        XCTAssertFalse(FeedbackSubmissionRules.canSubmit("   "))
        XCTAssertTrue(FeedbackSubmissionRules.canSubmit("a"))
        XCTAssertEqual(FeedbackSubmissionRules.unicodeScalarCount("👍"), 1)
        XCTAssertFalse(FeedbackSubmissionRules.canSubmit(String(repeating: "字", count: 1001)))
        XCTAssertTrue(FeedbackSubmissionRules.canSubmit(String(repeating: "字", count: 1000)))
    }
}
