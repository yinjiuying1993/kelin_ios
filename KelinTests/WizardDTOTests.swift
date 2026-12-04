import XCTest
@testable import Kelin

final class WizardDTOTests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()

    func testBirthChartRequestEncodesOnlyContractKeys() throws {
        let body = try APIDecoding.encodeBody(
            WizardBirthChartRequestDTO(
                clientID: UUID(uuidString: "00000000-0000-4000-8000-0000000000c1")!,
                calendar: "solar",
                year: 1998,
                month: 3,
                day: 21,
                hour: 12,
                leapMonth: false,
                gender: "female"
            )
        )
        let object = try jsonObject(body)
        XCTAssertEqual(
            (object["client_id"] as? String)?.lowercased(),
            "00000000-0000-4000-8000-0000000000c1"
        )
        XCTAssertEqual(object["calendar"] as? String, "solar")
        XCTAssertEqual((object["year"] as? NSNumber)?.intValue, 1998)
        XCTAssertEqual((object["month"] as? NSNumber)?.intValue, 3)
        XCTAssertEqual((object["day"] as? NSNumber)?.intValue, 21)
        XCTAssertEqual((object["hour"] as? NSNumber)?.intValue, 12)
        XCTAssertEqual(object["leap_month"] as? Bool, false)
        XCTAssertEqual(object["gender"] as? String, "female")
        XCTAssertNil(object["pillars"])
        XCTAssertNil(object["minute"])
        XCTAssertNil(object["question"])
    }

    func testDivinationRequestDoesNotEncodeHexagramFields() throws {
        let body = try APIDecoding.encodeBody(
            WizardDivinationRequestDTO(
                clientID: UUID(uuidString: "00000000-0000-4000-8000-0000000000c2")!,
                numbers: [8, 16],
                question: "问一下"
            )
        )
        let object = try jsonObject(body)
        let numbers = try XCTUnwrap(object["numbers"] as? [Any]).compactMap { value -> Int? in
            (value as? NSNumber)?.intValue
        }
        XCTAssertEqual(numbers, [8, 16])
        XCTAssertEqual(object["question"] as? String, "问一下")
        XCTAssertNil(object["primary_name"])
        XCTAssertNil(object["changed_name"])
        XCTAssertNil(object["upper"])
        XCTAssertNil(object["lower"])
    }

    func testTarotRequestDoesNotEncodeCards() throws {
        let body = try APIDecoding.encodeBody(
            WizardTarotRequestDTO(
                clientID: UUID(uuidString: "00000000-0000-4000-8000-0000000000c3")!,
                question: "问一下"
            )
        )
        let object = try jsonObject(body)
        XCTAssertEqual(object["question"] as? String, "问一下")
        XCTAssertNil(object["cards"])
        XCTAssertNil(object["seed"])
        XCTAssertNil(object["time_factor"])
    }

    func testPeachReadingDecodesKnownFieldsAndIgnoresExtras() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000d1",
          "pillars": { "year": "甲子", "month": "乙丑", "day": "丙寅", "hour": "丁卯" },
          "gender": "female",
          "calendar": "solar",
          "leap_month": false,
          "pattern": "",
          "day_master": "",
          "marriage": "",
          "wealth": "",
          "career": "",
          "chart": { "ignored": true },
          "future_field": true
        }
        """
        let reading = WizardMapper.mapPeach(
            try decoder.decode(WizardPeachReadingDTO.self, from: Data(json.utf8))
        )
        XCTAssertEqual(reading.id.uuidString.lowercased(), "00000000-0000-4000-8000-0000000000d1")
        XCTAssertEqual(reading.pillars.year, "甲子")
        XCTAssertEqual(reading.pattern, "")
        XCTAssertEqual(reading.dayMaster, "")
        XCTAssertNil(reading.createdAt)
    }

    func testZiweiReadingDecodesWithoutPatternAndDayMaster() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000d2",
          "pillars": { "year": "甲子", "month": "乙丑", "day": "丙寅", "hour": "丁卯" },
          "gender": "male",
          "calendar": "lunar",
          "leap_month": true,
          "marriage": "婚姻",
          "career": "事业",
          "wealth": "",
          "created_at": "2026-11-19T03:00:00Z",
          "future_field": "keep"
        }
        """
        let reading = WizardMapper.mapZiwei(
            try decoder.decode(WizardZiweiReadingDTO.self, from: Data(json.utf8))
        )
        XCTAssertTrue(reading.leapMonth)
        XCTAssertEqual(reading.marriage, "婚姻")
        XCTAssertEqual(reading.wealth, "")
        XCTAssertNotNil(reading.createdAt)
    }

    func testDivinationReadingDecodesSampleCast() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000d3",
          "upper": 8,
          "lower": 8,
          "moving_line": 6,
          "primary_name": "坤为地",
          "changed_name": "山地剥",
          "question": "问一下",
          "grade": "中平签",
          "verse": "",
          "answer": "",
          "cast": { "ignored": true }
        }
        """
        let reading = WizardMapper.mapDivination(
            try decoder.decode(WizardDivinationReadingDTO.self, from: Data(json.utf8))
        )
        XCTAssertEqual(reading.upper, 8)
        XCTAssertEqual(reading.lower, 8)
        XCTAssertEqual(reading.movingLine, 6)
        XCTAssertEqual(reading.primaryName, "坤为地")
        XCTAssertEqual(reading.changedName, "山地剥")
    }

    func testTarotReadingUsesReversedCodingKey() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000d4",
          "question": "问一下",
          "cards": [
            { "position": "past", "name": "甲牌", "reversed": false },
            { "position": "present", "name": "乙牌", "reversed": true },
            { "position": "future", "name": "丙牌", "reversed": false }
          ],
          "past": "",
          "present": "",
          "future": "",
          "seed": 1,
          "time_factor": "ignored"
        }
        """
        let reading = WizardMapper.mapTarot(
            try decoder.decode(WizardTarotReadingDTO.self, from: Data(json.utf8))
        )
        XCTAssertEqual(reading.cards.count, 3)
        XCTAssertEqual(reading.cards[0].position, "past")
        XCTAssertFalse(reading.cards[0].isReversed)
        XCTAssertEqual(reading.cards[1].name, "乙牌")
        XCTAssertTrue(reading.cards[1].isReversed)
        XCTAssertEqual(reading.cards[2].position, "future")
    }

    func testReadingListDecodesSampleAndEmptyPage() throws {
        let json = """
        {
          "items": [
            {
              "id": "00000000-0000-4000-8000-0000000000d1",
              "kind": "peach_blossom",
              "created_at": "2026-11-19T03:00:00Z",
              "summary": "阳历 1998-03-21 12时",
              "future_field": "keep"
            }
          ],
          "next_cursor": null,
          "has_more": false
        }
        """
        let page = WizardMapper.mapList(
            try decoder.decode(WizardReadingListPageDTO.self, from: Data(json.utf8))
        )
        XCTAssertEqual(page.items.count, 1)
        XCTAssertEqual(page.items[0].kind, .peachBlossom)
        XCTAssertEqual(page.items[0].summary, "阳历 1998-03-21 12时")
        XCTAssertFalse(page.hasMore)
        XCTAssertNil(page.nextCursor)

        let empty = """
        { "items": [], "next_cursor": null, "has_more": false }
        """
        let emptyPage = WizardMapper.mapList(
            try decoder.decode(WizardReadingListPageDTO.self, from: Data(empty.utf8))
        )
        XCTAssertTrue(emptyPage.items.isEmpty)
        XCTAssertFalse(emptyPage.hasMore)
    }

    func testWizardFailureCodesMapIndependently() {
        XCTAssertEqual(
            APIErrorMapper.map(
                APIErrorPayload(code: "CHART_FAILED", message: "x", retryable: false),
                requestID: "chart"
            ),
            .chartFailed
        )
        XCTAssertEqual(
            APIErrorMapper.map(
                APIErrorPayload(code: "CAST_FAILED", message: "x", retryable: false),
                requestID: "cast"
            ),
            .castFailed
        )
        XCTAssertEqual(
            APIErrorMapper.map(
                APIErrorPayload(code: "DRAW_FAILED", message: "x", retryable: false),
                requestID: "draw"
            ),
            .drawFailed
        )
        XCTAssertEqual(AppError.chartFailed.diagnosticCode, "CHART_FAILED")
        XCTAssertEqual(AppError.castFailed.diagnosticCode, "CAST_FAILED")
        XCTAssertEqual(AppError.drawFailed.diagnosticCode, "DRAW_FAILED")
    }

    private func jsonObject(_ data: Data) throws -> [String: Any] {
        let object = try JSONSerialization.jsonObject(with: data)
        return try XCTUnwrap(object as? [String: Any])
    }
}
