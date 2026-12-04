import XCTest
@testable import Kelin

final class RoomHotspotTests: XCTestCase {
    func testAllHotspotsHaveVoiceOverLabelAndHint() {
        for hotspot in RoomHotspot.allCases {
            XCTAssertFalse(
                RoomHotspotRules.accessibilityLabel(for: hotspot).isEmpty,
                "missing label: \(hotspot.rawValue)"
            )
            XCTAssertFalse(
                RoomHotspotRules.accessibilityHint(for: hotspot).isEmpty,
                "missing hint: \(hotspot.rawValue)"
            )
        }
    }

    func testHotspotMinimumTouchTargetIsAtLeast44() {
        XCTAssertGreaterThanOrEqual(RoomHotspotRules.minimumTouchTarget, 44)
        XCTAssertEqual(RoomHotspotRules.minimumTouchTarget, KelinSize.minimumTouchTarget)
    }

    func testDockKeepsExactlyThreeEntries() {
        XCTAssertEqual(RoomHotspotRules.dockEntryCount, 3)
        XCTAssertLessThanOrEqual(RoomHotspotRules.dockEntryCount, 3)
    }

    func testMoreMenuHasFourSecondaryDestinations() {
        XCTAssertEqual(
            RoomHotspotRules.moreMenuDestinations,
            [.memory, .messages, .social, .settings]
        )
    }

    func testStaticHotspotDestinationsMatchS01() {
        XCTAssertFalse(
            RoomHotspot.allCases.contains { hotspot in
                let name = hotspot.rawValue.lowercased()
                return name.contains("scholar")
                    || name.contains("weather")
                    || name.contains("layer")
                    || name == "eyemark"
            }
        )
        let spoken = RoomHotspot.allCases
            .flatMap {
                [
                    RoomHotspotRules.accessibilityLabel(for: $0),
                    RoomHotspotRules.accessibilityHint(for: $0),
                ]
            }
            .joined()
        XCTAssertFalse(spoken.contains("学者"))
        XCTAssertFalse(spoken.contains("天气"))
        XCTAssertFalse(spoken.contains("眼光刻痕"))
        XCTAssertEqual(RoomHotspotRules.action(for: .paperNote), .showPaperNote)
        XCTAssertEqual(RoomHotspotRules.action(for: .footprint), .openSocial)
        XCTAssertEqual(RoomHotspotRules.action(for: .artifact), .none)
        XCTAssertFalse(RoomHotspotRules.accessibilityHint(for: .artifact).contains("见闻"))
        XCTAssertEqual(RoomHotspotRules.action(for: .bookshelf), .openMemory)
        XCTAssertEqual(RoomHotspotRules.action(for: .more), .showMoreMenu)
    }

    func testSpiritFirstTapShowsBubbleSecondTapOpensChat() {
        var session = RoomSpiritTapSession()
        XCTAssertEqual(session.registerTap(), .showSpiritDialogue)
        XCTAssertEqual(session.tapCount, 1)
        XCTAssertEqual(session.registerTap(), .openChat)
        XCTAssertEqual(session.tapCount, 0)
    }

    func testSpiritSingleTapExpiresWithoutEnteringChat() {
        var session = RoomSpiritTapSession()
        XCTAssertEqual(session.registerTap(), .showSpiritDialogue)
        session.expireIfSingleTap()
        XCTAssertEqual(session.tapCount, 0)
        XCTAssertEqual(session.registerTap(), .showSpiritDialogue)
    }

    func testSpiritTapSessionIsPageLocalAndResettable() {
        var session = RoomSpiritTapSession()
        _ = session.registerTap()
        session.reset()
        XCTAssertEqual(session.registerTap(), .showSpiritDialogue)
    }

    func testLostRecallGuidePointsAtFoodWithoutPunishmentCopy() {
        let copy = [
            LostRecallGuide.title,
            LostRecallGuide.message,
            LostRecallGuide.foodButton,
        ].joined()

        XCTAssertFalse(LostRecallGuide.foodButton.contains("投喂"))
        XCTAssertNotEqual(LostRecallGuide.foodButton, "去投喂口粮")
        for word in ["死亡", "惩罚", "复活", "清空记忆", "扣羁绊", "倒计时", "见闻"] {
            XCTAssertFalse(copy.contains(word), word)
        }
    }

    func testPaperNoteKeepsTheSingleServerLetter() {
        let letters = RoomRules.primaryLetters(letterKey: "study_pact")
        XCTAssertEqual(letters.map(\.titleKey), ["study_pact"])
        XCTAssertEqual(letters.first?.displayTitle, String(localized: "共学回讲"))
        XCTAssertTrue(RoomRules.primaryLetters(letterKey: nil).isEmpty)
        XCTAssertEqual(
            RoomHotspotRules.accessibilityHint(for: .paperNote),
            String(localized: "打开这张字条")
        )
    }
}

@MainActor
final class RoomHotspotViewModelTests: XCTestCase {
    func testViewModelSpiritTapOpensChatImmediately() {
        let viewModel = makeViewModel()
        XCTAssertEqual(viewModel.registerSpiritTap(), .openChat)
        XCTAssertNil(viewModel.dialogueLine)
    }

    func testViewModelHomeTapDoesNotRequireASecondTap() {
        let viewModel = makeViewModel()
        XCTAssertEqual(viewModel.registerSpiritTap(), .openChat)
        XCTAssertEqual(viewModel.registerSpiritTap(), .openChat)
    }

    func testLostSpiritTapOpensRecallGuideInsteadOfChat() {
        let viewModel = makeViewModel(status: .lost)
        XCTAssertEqual(viewModel.action(for: .spirit), .openRecallGuide)
        XCTAssertEqual(viewModel.registerSpiritTap(), .openRecallGuide)
        XCTAssertNil(viewModel.dialogueLine)
        XCTAssertEqual(viewModel.scene.primaryDockAction, .recall)
    }

    func testStudyAndAwayTapsShowDestinationInsteadOfHomeChat() {
        let study = makeViewModel(status: .study)
        XCTAssertEqual(study.registerSpiritTap(), .none)
        XCTAssertEqual(study.dialogueLine, PresenceShortCopy.line(for: .study))
        XCTAssertFalse(RoomHotspotRules.dialogueLines.contains(study.dialogueLine ?? ""))

        let away = makeViewModel(status: .away)
        XCTAssertEqual(away.registerSpiritTap(), .openSocial)
        XCTAssertEqual(away.dialogueLine, PresenceShortCopy.line(for: .away))
        XCTAssertFalse(RoomHotspotRules.dialogueLines.contains(away.dialogueLine ?? ""))
        XCTAssertNil(PresenceShortCopy.line(for: .home))
        XCTAssertNil(PresenceShortCopy.route(for: .study))
        XCTAssertEqual(PresenceShortCopy.route(for: .away), .social)
    }

    private func makeViewModel(status: SpiritStatus = .home) -> RoomViewModel {
        RoomViewModel(
            spirit: Spirit(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
                userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
                name: "雾生",
                egg: .warm,
                inviteCode: "ABCD2345",
                stage: .whelp,
                status: status,
                preferences: SpiritPreferences(
                    ttsOn: false,
                    pushOn: false,
                    visitOn: true,
                    dndStart: "23:00",
                    dndEnd: "08:00",
                    timezone: "Asia/Shanghai",
                    defaultCity: nil,
                    locationWeatherOn: false,
                    remoteSearchOn: true
                ),
                awayUntil: nil,
                studyUntil: nil,
                lastInteractAt: Date(timeIntervalSince1970: 1_700_000_000),
                createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                updatedAt: Date(timeIntervalSince1970: 1_700_000_000),
                version: 1
            ),
            room: RoomSnapshot(
                stageImageKey: "whelp_image",
                letterKey: nil,
                textStatus: "它不在",
                status: status
            ),
            isOffline: false
        )
    }

    func testLostFoodRecallForwardsOnlyTheServerPatch() async throws {
        let probe = FoodRecallProbe()
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let account = UUID(uuidString: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa")!
        var forwarded: [SpiritStatus] = []
        let model = RoomViewModel(
            spirit: lostSpirit(),
            room: RoomSnapshot(
                stageImageKey: "whelp_image",
                letterKey: "lost_recall",
                textStatus: "它走丢了",
                status: .lost
            ),
            isOffline: false,
            recallService: probe,
            clientIDs: P16P20ClientIDStore(localStore: LocalStore(modelContainer: container)),
            accountUserID: account,
            onPatch: { patch in
                if let status = patch.spirit?.status {
                    forwarded.append(status)
                }
            }
        )

        let home = RoomViewModel(
            spirit: lostSpirit(status: .home),
            room: nil,
            isOffline: false,
            recallService: probe
        )
        home.submitFoodRecall()
        XCTAssertEqual(await probe.callCount, 0)

        await probe.failNext()
        model.submitFoodRecall()
        await probe.waitUntilCalls(atLeast: 1)
        while model.recallMessage == nil {
            await Task.yield()
        }
        XCTAssertTrue(forwarded.isEmpty)
        XCTAssertEqual(model.scene.primaryState, .lost)

        model.submitFoodRecall()
        await probe.waitUntilCalls(atLeast: 2)
        while forwarded.count < 1 {
            await Task.yield()
        }
        let calls = await probe.calls
        XCTAssertEqual(calls.count, 2)
        XCTAssertEqual(calls[0], calls[1])
        XCTAssertEqual(forwarded, [.home])
        XCTAssertEqual(model.scene.primaryState, .lost)
    }

    func testAwayRecallSubmitsFoodAndHidesWhenAlreadyHome() async throws {
        let probe = FoodRecallProbe()
        let container = try KelinModelContainerFactory.makeInMemoryContainer()
        let account = UUID(uuidString: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb")!
        var forwarded: [SpiritStatus] = []
        let model = RoomViewModel(
            spirit: lostSpirit(status: .away),
            room: RoomSnapshot(
                stageImageKey: "formed_image",
                letterKey: nil,
                textStatus: "away",
                status: .away
            ),
            isOffline: false,
            recallService: probe,
            clientIDs: P16P20ClientIDStore(localStore: LocalStore(modelContainer: container)),
            accountUserID: account,
            onPatch: { patch in
                if let status = patch.spirit?.status {
                    forwarded.append(status)
                }
            }
        )

        XCTAssertTrue(model.showsAwayRecall)

        let home = RoomViewModel(
            spirit: lostSpirit(status: .home),
            room: RoomSnapshot(
                stageImageKey: "formed_image",
                letterKey: nil,
                textStatus: "home",
                status: .home
            ),
            isOffline: false,
            recallService: probe
        )
        home.submitFoodRecall()
        XCTAssertEqual(await probe.callCount, 0)

        await probe.failNext()
        model.submitFoodRecall()
        await probe.waitUntilCalls(atLeast: 1)
        while model.recallMessage == nil {
            await Task.yield()
        }
        XCTAssertTrue(forwarded.isEmpty)
        XCTAssertEqual(model.scene.primaryState, .away)
        XCTAssertTrue(model.showsAwayRecall)
        while model.isRecalling {
            await Task.yield()
        }

        model.submitFoodRecall()
        await probe.waitUntilCalls(atLeast: 2)
        while forwarded.count < 1 || model.isRecalling {
            await Task.yield()
        }
        let retried = await probe.calls
        XCTAssertEqual(retried.count, 2)
        XCTAssertEqual(retried[0], retried[1])
        XCTAssertEqual(forwarded, [.home])

        await probe.failNext(with: .spiritNotAway)
        model.submitFoodRecall()
        await probe.waitUntilCalls(atLeast: 3)
        while model.showsAwayRecall {
            await Task.yield()
        }
        XCTAssertEqual(model.recallMessage, ErrorCopy.app(.spiritNotAway).message)
        let blockedCount = await probe.callCount
        model.submitFoodRecall()
        await Task.yield()
        XCTAssertEqual(await probe.callCount, blockedCount)
    }

    private func lostSpirit(status: SpiritStatus = .lost) -> Spirit {
        Spirit(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
            userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
            name: "雾生",
            egg: .warm,
            inviteCode: "ABCD2345",
            stage: .whelp,
            status: status,
            preferences: SpiritPreferences(
                ttsOn: false,
                pushOn: false,
                visitOn: true,
                dndStart: "23:00",
                dndEnd: "08:00",
                timezone: "Asia/Shanghai",
                defaultCity: nil,
                locationWeatherOn: false,
                remoteSearchOn: true
            ),
            awayUntil: nil,
            studyUntil: nil,
            lastInteractAt: Date(timeIntervalSince1970: 1_700_000_000),
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_700_000_000),
            version: 4
        )
    }
}

private actor FoodRecallProbe: RecallServiceProtocol {
    private(set) var calls: [UUID] = []
    private var fail = false
    private var nextError: AppError?
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func failNext() {
        fail = true
        nextError = nil
    }

    func failNext(with error: AppError) {
        fail = true
        nextError = error
    }

    var callCount: Int { calls.count }

    func recallWithFood(clientID: UUID) async throws -> SessionPatch {
        calls.append(clientID)
        resume()
        if fail {
            fail = false
            throw nextError ?? AppError.networkUnavailable
        }
        return SessionPatch(
            snapshotVersion: 9,
            spirit: Spirit(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
                userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
                name: "雾生",
                egg: .warm,
                inviteCode: "ABCD2345",
                stage: .whelp,
                status: .home,
                preferences: SpiritPreferences(
                    ttsOn: false,
                    pushOn: false,
                    visitOn: true,
                    dndStart: "23:00",
                    dndEnd: "08:00",
                    timezone: "Asia/Shanghai",
                    defaultCity: nil,
                    locationWeatherOn: false,
                    remoteSearchOn: true
                ),
                awayUntil: nil,
                studyUntil: nil,
                lastInteractAt: Date(timeIntervalSince1970: 1_700_000_000),
                createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                updatedAt: Date(timeIntervalSince1970: 1_700_000_000),
                version: 5
            ),
            preferences: nil,
            room: nil,
            onboarding: nil,
            serverTime: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }

    func waitUntilCalls(atLeast count: Int) async {
        if calls.count >= count { return }
        await withCheckedContinuation { continuation in
            if calls.count >= count {
                continuation.resume()
            } else {
                waiters.append(continuation)
            }
        }
    }

    private func resume() {
        let pending = waiters
        waiters.removeAll()
        pending.forEach { $0.resume() }
    }
}
