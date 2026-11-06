import XCTest
@testable import Kelin

final class RoomRulesTests: XCTestCase {
    func testHomeSceneUsesServerStatusText() {
        let scene = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .home),
                room: sampleRoom(textStatus: "门口有足迹"),
                isOffline: false
            )
        )

        XCTAssertEqual(scene.primaryState, .home)
        XCTAssertTrue(scene.spiritVisible)
        XCTAssertEqual(scene.title, "雾生")
        XCTAssertEqual(scene.statusText, "门口有足迹")
        XCTAssertEqual(scene.stageImageName, "whelp_image")
        XCTAssertEqual(scene.primaryDockAction, .chat)
        XCTAssertNil(scene.offlineBannerText)
    }

    func testStudyAwayAndLostScenesMapDistinctPresentation() {
        let study = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .study),
                room: sampleRoom(status: .study, textStatus: "它出去学了"),
                isOffline: false
            )
        )
        let away = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .away),
                room: sampleRoom(status: .away, textStatus: "它去了朋友家"),
                isOffline: false
            )
        )
        let lost = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .lost),
                room: sampleRoom(
                    status: .lost,
                    textStatus: String(localized: "房间里还留着一点温度")
                ),
                isOffline: false
            )
        )

        XCTAssertEqual(study.primaryState, .study)
        XCTAssertFalse(study.spiritVisible)
        XCTAssertEqual(study.title, String(localized: "它出去学了"))
        XCTAssertEqual(study.primaryDockAction, .chat)

        XCTAssertEqual(away.primaryState, .away)
        XCTAssertFalse(away.spiritVisible)
        XCTAssertEqual(away.title, String(localized: "它去了朋友家"))
        XCTAssertEqual(away.primaryDockAction, .social)

        XCTAssertEqual(lost.primaryState, .lost)
        XCTAssertFalse(lost.spiritVisible)
        XCTAssertEqual(lost.title, String(localized: "它不在"))
        XCTAssertEqual(lost.statusText, String(localized: "房间里还留着一点温度"))
        XCTAssertEqual(lost.primaryDockAction, .recall)
    }

    func testOfflineOverlayDoesNotChangePrimaryState() {
        let scene = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .away),
                room: sampleRoom(status: .away),
                isOffline: true
            )
        )

        XCTAssertEqual(scene.primaryState, .away)
        XCTAssertTrue(scene.isOffline)
        XCTAssertEqual(scene.offlineBannerText, String(localized: "连不上，房间还在"))
        XCTAssertEqual(scene.title, String(localized: "它去了朋友家"))
        XCTAssertEqual(scene.primaryDockAction, .history)
    }

    func testRoomRendersFromServerFieldsWithoutWeatherLayers() {
        let scene = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .lost),
                room: sampleRoom(status: .lost, textStatus: "它走丢了", letterKey: "lost_recall"),
                isOffline: true
            )
        )

        XCTAssertEqual(scene.primaryState, .lost)
        XCTAssertEqual(scene.statusText, "它走丢了")
        XCTAssertEqual(scene.stageImageName, "whelp_image")
        XCTAssertEqual(scene.letter?.titleKey, "lost_recall")
        XCTAssertEqual(scene.offlineBannerText, String(localized: "连不上，房间还在"))
    }

    func testPrimaryStatePriorityUsesLostStudyAwayHome() {
        XCTAssertEqual(
            RoomRules.resolvePrimaryState(from: [.home, .away, .study, .lost]),
            .lost
        )
        XCTAssertEqual(
            RoomRules.resolvePrimaryState(from: [.home, .away, .study]),
            .study
        )
        XCTAssertEqual(
            RoomRules.resolvePrimaryState(from: [.home, .away]),
            .away
        )
    }

    func testConflictingServerStatusesKeepHigherPriority() {
        let scene = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .lost),
                room: sampleRoom(status: .home, textStatus: "在家"),
                isOffline: false
            )
        )

        XCTAssertEqual(scene.primaryState, .lost)
        XCTAssertEqual(RoomRules.displayedStatus(room: .home, spirit: .away), .away)
        XCTAssertEqual(RoomRules.displayedStatus(room: .study, spirit: .away), .study)
        XCTAssertEqual(RoomRules.displayedStatus(room: nil, spirit: .home), .home)
    }

    func testOldLastInteractDoesNotSwitchHomeToAway() {
        var spirit = sampleSpirit(status: .home)
        spirit.lastInteractAt = Date(timeIntervalSince1970: 0)
        spirit.awayUntil = Date(timeIntervalSince1970: 0)

        let scene = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: spirit,
                room: sampleRoom(status: .home, textStatus: "在家"),
                isOffline: false
            )
        )

        XCTAssertEqual(scene.primaryState, .home)
        XCTAssertEqual(scene.statusText, "在家")
    }

    func testHomeFooterShowsServerHungerAndEnergyBands() {
        let spirit = sampleSpirit(
            status: .home,
        )
        let low = RoomViewModel(
            spirit: spirit,
            room: sampleRoom(textStatus: "在家"),
            isOffline: false
        )
        XCTAssertEqual(low.footerStatusLine, "在家")

        let highSpirit = sampleSpirit(
            status: .home,
        )
        let high = RoomViewModel(
            spirit: highSpirit,
            room: sampleRoom(textStatus: "在家"),
            isOffline: false
        )
        XCTAssertEqual(high.footerStatusLine, "在家")
    }

    func testHomeHidesMachineStatusAndShowsServerEmotion() {
        let model = RoomViewModel(
            spirit: sampleSpirit(status: .home),
            room: RoomSnapshot(
                stageImageKey: "whelp_image",
                letterKey: nil,
                textStatus: "home",
                status: .home
            ),
            isOffline: false
        )

        XCTAssertEqual(model.textStatusLine, "")
        XCTAssertEqual(model.topBarSubtitle, "")
    }

    func testOpenedAppShowsServerTextStatusBesideHungerAndOffline() {
        let spirit = sampleSpirit(
            status: .home,
        )
        let due = RoomViewModel(
            spirit: spirit,
            room: sampleRoom(textStatus: "约定到了"),
            isOffline: false
        )
        XCTAssertEqual(due.textStatusLine, "约定到了")
        XCTAssertNil(due.scene.offlineBannerText)
        XCTAssertEqual(due.scene.primaryState, .home)

        let lost = RoomViewModel(
            spirit: sampleSpirit(status: .lost),
            room: sampleRoom(status: .lost, textStatus: "它走丢了"),
            isOffline: true
        )
        XCTAssertEqual(lost.textStatusLine, "它走丢了")
        XCTAssertEqual(lost.scene.primaryState, .lost)
        XCTAssertEqual(lost.scene.offlineBannerText, String(localized: "连不上，房间还在"))

        let study = RoomViewModel(
            spirit: sampleSpirit(status: .study),
            room: sampleRoom(status: .study, textStatus: "共学回讲"),
            isOffline: false
        )
        XCTAssertEqual(study.textStatusLine, "共学回讲")
    }

    func testAwayFooterUsesServerTextStatus() {
        let model = RoomViewModel(
            spirit: sampleSpirit(status: .away),
            room: sampleRoom(status: .away, textStatus: "它去了朋友家"),
            isOffline: false
        )

        XCTAssertEqual(model.footerStatusLine, "它去了朋友家")
    }

    func testOfflineIsNotAFifthState() {
        for status in [SpiritStatus.home, .study, .away, .lost] {
            let scene = RoomRules.makeScene(
                from: RoomRulesInput(
                    spirit: sampleSpirit(status: status),
                    room: sampleRoom(status: status),
                    isOffline: true
                )
            )

            XCTAssertEqual(scene.primaryState, status)
            XCTAssertTrue(scene.isOffline)
            XCTAssertNotNil(scene.offlineBannerText)
        }
    }

    func testLetterKeyMapsWithoutPrivateContent() {
        let scene = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .lost),
                room: sampleRoom(status: .lost, letterKey: "room.letter.lost"),
                isOffline: false
            )
        )

        XCTAssertEqual(scene.letter?.titleKey, "room.letter.lost")
        XCTAssertEqual(scene.letter?.displayTitle, String(localized: "我想起那盏坏掉的灯。"))
    }

    func testServerLetterIsTheOnlyPrimaryNote() {
        let scene = RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: sampleSpirit(status: .lost),
                room: sampleRoom(status: .lost, letterKey: "lost_recall"),
                isOffline: false
            )
        )
        let letters = RoomRules.primaryLetters(letterKey: "lost_recall")

        XCTAssertEqual(letters.map(\.titleKey), ["lost_recall"])
        XCTAssertEqual(scene.letter?.titleKey, letters.first?.titleKey)
        XCTAssertEqual(scene.letter?.displayTitle, String(localized: "我想起那盏坏掉的灯。"))
        XCTAssertTrue(RoomRules.primaryLetters(letterKey: nil).isEmpty)
        for other in ["promise_due", "pact_ready", "study_pact", "away_visit", "care_in_app"] {
            XCTAssertNotEqual(scene.letter?.titleKey, other)
        }
    }

    func testStageImageFollowsServerKeyNotMood() {
        let calm = scene(stageImageKey: "whelp_image", emotion: "平静", mood: 10, stage: .awake)
        let stirred = scene(stageImageKey: "whelp_image", emotion: "想说话", mood: 90, stage: .formed)

        XCTAssertEqual(calm.stageImageName, "whelp_image")
        XCTAssertEqual(stirred.stageImageName, calm.stageImageName)
        XCTAssertEqual(
            scene(stageImageKey: "formed_image", emotion: "平静", mood: 10, stage: .whelp).stageImageName,
            "formed_image"
        )
        XCTAssertEqual(
            scene(stageImageKey: "awake_image", emotion: "想说话", mood: 90, stage: .whelp).stageImageName,
            "awake_image"
        )
        XCTAssertEqual(RoomRules.stageImageName(roomKey: nil), "whelp_image")
    }

    func testStageImageFollowsServerKeyNotTraits() {
        let highTraits = scene(
            stageImageKey: "whelp_image",
            emotion: "平静",
            mood: 100,
            stage: .awake,
            bond: 100,
        )
        let lowTraits = scene(
            stageImageKey: "whelp_image",
            emotion: "不安",
            mood: 0,
            stage: .formed,
            bond: 0,
        )

        XCTAssertEqual(highTraits.stageImageName, "whelp_image")
        XCTAssertEqual(lowTraits.stageImageName, "whelp_image")
        XCTAssertEqual(
            scene(
                stageImageKey: "formed_image",
                emotion: "平静",
                mood: 10,
                stage: .whelp,
                bond: 100,
            ).stageImageName,
            "formed_image"
        )
        XCTAssertEqual(
            scene(
                stageImageKey: "awake_image",
                emotion: "想说话",
                mood: 10,
                stage: .whelp,
                bond: 0,
            ).stageImageName,
            "awake_image"
        )
        XCTAssertEqual(RoomRules.stageImageName(roomKey: "not_a_stage"), "whelp_image")
    }

    private func scene(
        stageImageKey: String,
        emotion: String,
        mood: Int,
        stage: SpiritStage,
        hunger: Int = 80,
        energy: Int = 80,
        bond: Int = 0,
    ) -> RoomSceneModel {
        let spirit = sampleSpirit(
            status: .home,
            stage: stage
        )
        return RoomRules.makeScene(
            from: RoomRulesInput(
                spirit: spirit,
                room: RoomSnapshot(
                    stageImageKey: stageImageKey,
                    letterKey: nil,
                    textStatus: "在家",
                    status: .home
                ),
                isOffline: false
            )
        )
    }

    private func sampleSpirit(
        status: SpiritStatus,
        stage: SpiritStage = .whelp
    ) -> Spirit {
        Spirit(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
            userID: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!,
            name: "雾生",
            egg: .warm,
            inviteCode: "ABCD2345",
            stage: stage,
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
        )
    }

    private func sampleRoom(
        status: SpiritStatus = .home,
        textStatus: String = "在家",
        letterKey: String? = nil
    ) -> RoomSnapshot {
        RoomSnapshot(
            stageImageKey: "whelp_image",
            letterKey: letterKey,
            textStatus: textStatus,
            status: status
        )
    }
}
