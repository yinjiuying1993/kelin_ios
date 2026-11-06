import XCTest
@testable import Kelin

final class ChatMessageTextTests: XCTestCase {
    func testNewsItemsBreakOntoTheirOwnLines() {
        let packed = """
        今天的热搜里有几个娱乐相关的"瓜"： 1. **黄子韬经典发言原来是假的** — 网传他的一些金句其实是伪造的。[详情](https://ent.sina.cn/a) 2. **女主播揭露团播潜规则，被要求陪大哥** — 有女主播爆料直播行业内部一些不为人知的操作。[详情](https://www.kankanews.com/b) 3. **国内一半AI算力被指在造爽剧** — 有观点认为大量AI算力资源被消耗在短剧制作上。[详情](https://finance.sina.com.cn/c) 4. **男子为演霸总偷拆别人千万精装房** — 一个人为了拍短视频演霸总角色，擅自拆除他人装修的豪宅。[详情](https://www.thepaper.cn/d)

        如果想看更详细的某条新闻，我可以帮你进一步查询！
        """

        let source = ChatMessageText.displaySource(from: packed)
        let lines = source.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        XCTAssertEqual(lines.filter { $0.hasPrefix("1.") || $0.hasPrefix("2.") || $0.hasPrefix("3.") || $0.hasPrefix("4.") }.count, 4)
        XCTAssertTrue(lines.contains { $0.hasPrefix("1. **黄子韬") })
        XCTAssertTrue(lines.contains { $0.hasPrefix("4. **男子为演霸总") })
        XCTAssertFalse(source.contains("： 1."))

        let rendered = ChatMessageText.attributed(from: packed)
        let plain = String(rendered.characters)
        XCTAssertFalse(plain.contains("**"))
        XCTAssertTrue(plain.contains("黄子韬经典发言原来是假的"))
        XCTAssertEqual(rendered.runs.compactMap(\.link).count, 4)
    }

    func testEscapedNewlinesAndBreakTagsBecomeRealBreaks() {
        let raw = "今天的热搜：\\n\\n1. **第一条** — 说明。[详情](https://example.com/1)<br>2. **第二条** — 说明。[详情](https://example.com/2)"
        let source = ChatMessageText.displaySource(from: raw)

        XCTAssertFalse(source.contains("\\n"))
        XCTAssertFalse(source.contains("<br>"))
        XCTAssertTrue(source.contains("\n1. **第一条**"))
        XCTAssertTrue(source.contains("\n2. **第二条**"))
    }

    func testBareWebURLBecomesALinkAndMarkdownDetailStaysOneLink() {
        let raw = "伪造的。https://ent.sina.cn/2026-10-16/detail-inivksmm7040825.d.html。[详情](https://www.kankanews.com/detail/1OwGA7XZzyE)"
        let rendered = ChatMessageText.attributed(from: raw)
        let links = rendered.runs.compactMap(\.link).map(\.absoluteString)
        let plain = String(rendered.characters)

        XCTAssertEqual(links, [
            "https://ent.sina.cn/2026-10-16/detail-inivksmm7040825.d.html",
            "https://www.kankanews.com/detail/1OwGA7XZzyE"
        ])
        XCTAssertTrue(plain.contains("https://ent.sina.cn/2026-10-16/detail-inivksmm7040825.d.html"))
        XCTAssertTrue(plain.contains("详情"))
        XCTAssertFalse(plain.contains("]("))
        XCTAssertFalse(plain.contains("https://www.kankanews.com/detail/1OwGA7XZzyE"))
    }

    func testUnsafeURLIsNotLinked() {
        let raw = "别点 javascript:alert(1)，也别打开 file:///tmp/a.html"
        let rendered = ChatMessageText.attributed(from: raw)
        XCTAssertTrue(rendered.runs.compactMap(\.link).isEmpty)
    }

    func testDetailLinkStaysInsideTheApp() {
        let page = ChatLinkPage(
            validating: URL(string: "https://ent.sina.cn/2026-10-16/detail-inivksmm7040825.d.html")!
        )
        XCTAssertEqual(page?.url.host, "ent.sina.cn")
        XCTAssertNil(ChatLinkPage(validating: URL(string: "javascript:alert(1)")!))
        XCTAssertNil(ChatLinkPage(validating: URL(string: "file:///tmp/a.html")!))
    }

    func testOrdinarySentenceStaysOnOneLine() {
        let raw = "我买了 2. 个苹果，还行。"
        XCTAssertEqual(ChatMessageText.displaySource(from: raw), raw)
    }
}

final class ChatTimelineRulesTests: XCTestCase {
    func testYesterdayNightLabel() {
        let calendar = Calendar(identifier: .gregorian)
        var components = DateComponents(year: 2026, month: 9, day: 9, hour: 23, minute: 30)
        let yesterdayNight = calendar.date(from: components)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 9, day: 10, hour: 10))!

        XCTAssertEqual(
            ChatTimelineRules.dayDividerLabel(for: yesterdayNight, now: now, calendar: calendar),
            String(localized: "昨天夜里")
        )
    }

    func testTimelineInsertsDayDividerOncePerDay() {
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        let dayOne = MessagesDraftFixtures.sampleMessage(index: 1, createdAt: base)
        let dayOneLater = MessagesDraftFixtures.sampleMessage(index: 2, createdAt: base.addingTimeInterval(60))
        let dayTwo = MessagesDraftFixtures.sampleMessage(
            index: 3,
            createdAt: base.addingTimeInterval(86_400)
        )

        let items = ChatTimelineRules.timelineItems(from: [dayOne, dayOneLater, dayTwo], now: dayTwo.createdAt)

        let dividers = items.compactMap { item -> String? in
            if case let .dayDivider(label) = item { return label }
            return nil
        }
        let messages = items.compactMap { item -> ChatMessage? in
            if case let .message(message) = item { return message }
            return nil
        }

        XCTAssertEqual(dividers.count, 1)
        XCTAssertEqual(messages.count, 3)
    }

    func testChat1BubbleWidthRatios() {
        XCTAssertEqual(ChatLayout.spiritMaxWidthRatio, 0.78)
        XCTAssertEqual(ChatLayout.userMaxWidthRatio, 0.72)
        XCTAssertEqual(ChatLayout.headerHeight, 48)
        XCTAssertEqual(ChatLayout.composerControl, 44)
        XCTAssertEqual(ChatLayout.composerInnerHeight, 44)
        XCTAssertEqual(ChatLayout.bubbleVerticalPadding, 14)
        XCTAssertEqual(ChatLayout.voiceHoldHeight, 52)
        XCTAssertEqual(ChatLayout.voiceHoldCornerRadius, 14)
        XCTAssertEqual(ChatLayout.voiceHoldMaxWidth, 289)
        XCTAssertEqual(ChatLayout.voiceModeButtonWidth, 48)
        XCTAssertEqual(ChatLayout.voiceModeButtonCornerRadius, 16)
        XCTAssertEqual(ChatLayout.waveformHUDMaxWidth, 270)
        XCTAssertEqual(ChatLayout.waveformHUDHeight, 48)
        XCTAssertEqual(ChatLayout.waveformBarCount, 9)
        XCTAssertEqual(ChatLayout.waveformBarWidth, 3)
        XCTAssertEqual(ChatLayout.speechBarHeight, 40)
        XCTAssertEqual(ChatLayout.speechBarMinWidth, 136)
    }
}

final class ChatPresenceOverlayTests: XCTestCase {
    func testHomeKeepsComposerAndAwayStatesStayShort() {
        XCTAssertTrue(ChatPresenceRules.allowsNormalChat(.home))
        XCTAssertFalse(ChatPresenceRules.allowsNormalChat(.lost))
        XCTAssertNil(ChatPresenceRules.line(for: .home))
        XCTAssertNil(ChatPresenceRules.line(for: .lost))
        XCTAssertEqual(LostRecallGuide.foodButton, String(localized: "叫它回来"))

        XCTAssertFalse(ChatPresenceRules.allowsNormalChat(.study))
        XCTAssertEqual(ChatPresenceRules.line(for: .study), String(localized: "它在学。"))
        XCTAssertFalse(ChatPresenceRules.line(for: .study)?.contains("陪") ?? true)

        XCTAssertFalse(ChatPresenceRules.allowsNormalChat(.away))
        XCTAssertEqual(ChatPresenceRules.line(for: .away), String(localized: "它去了朋友家。"))
        XCTAssertFalse(ChatPresenceRules.line(for: .away)?.contains("陪") ?? true)
    }

    func testOverlayRidesTheNextTurnAndIsNotAMemoryRow() {
        let named = ChatOverlayRules.applying("以后叫我阿年", to: .empty)
        XCTAssertEqual(named.address, "阿年")
        XCTAssertEqual(ChatOverlayRules.memoryRows(from: named), [])

        let next = ChatOverlayRules.applying("今天好累", to: named)
        XCTAssertEqual(next.address, "阿年")

        let banned = ChatOverlayRules.applying("别叫我宝宝", to: next)
        XCTAssertEqual(banned.forbiddenAddress, "宝宝")
        XCTAssertEqual(banned.address, "阿年")
        XCTAssertEqual(ChatOverlayRules.memoryRows(from: banned), [])

        let forgotten = ChatOverlayRules.applying("香菜别记", to: banned)
        XCTAssertEqual(forgotten.doNotRemember, "香菜")

        let corrected = ChatOverlayRules.applying("你记错了，我不吃香菜", to: forgotten)
        XCTAssertEqual(corrected.correction, "你记错了，我不吃香菜")
        XCTAssertEqual(ChatOverlayRules.memoryRows(from: corrected), [])
    }
}
