import XCTest
@testable import Kelin

final class V3T15Tests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()
    private let spiritID = UUID(uuidString: "00000000-0000-4000-8000-0000000000a8")!

    func testSpiritPublicProfileMapperUsesContractFieldsOnly() throws {
        let json = """
        {
          "id": "00000000-0000-4000-8000-0000000000a8",
          "name": "雾生",
          "help_count": 2,
          "skills": [
            { "title": "泡茶", "rank_name": "门边学徒" },
            { "title": "温杯", "rank_name": null }
          ]
        }
        """
        let dto = try decoder.decode(SpiritPublicProfileDTO.self, from: Data(json.utf8))
        let profile = AskMapper.mapSpiritPublicProfile(dto)
        let presentation = AskMapper.presentationProfile(profile)
        XCTAssertEqual(presentation.name, "雾生")
        XCTAssertEqual(presentation.helpCount, 2)
        XCTAssertEqual(presentation.publicSkills.count, 2)
        XCTAssertTrue(presentation.publicSkills.allSatisfy { $0.summary.isEmpty })
    }

    @MainActor
    func testSpiritDetailViewModelLoadsMockProfile() async {
        let model = AskSpiritDetailViewModel(
            spiritID: spiritID.uuidString,
            askService: MockAskService(),
            usesRemoteAPI: false,
            isOffline: false
        )
        await model.load()
        XCTAssertEqual(model.profile?.name, String(localized: "雾生"))
        XCTAssertEqual(model.profile?.helpCount, 2)
    }

    func testMockAskServiceReturnsEmptySkillsProfile() async throws {
        let service = MockAskService()
        let paperID = AskSpiritPublicID.mockID(forSpiritName: String(localized: "素纸"))
        let profile = try await service.fetchSpiritPublicProfile(spiritID: paperID)
        XCTAssertEqual(profile.name, String(localized: "素纸"))
        XCTAssertTrue(profile.skills.isEmpty)
    }

    func testDetailMapperCarriesSpiritPublicID() {
        let record = AskQuestionRecord(
            id: UUID(),
            question: "问",
            spiritName: "雾生",
            spiritID: spiritID,
            rankName: "门边学徒",
            rated: false,
            rating: nil,
            turns: [
                AskTurn(role: "user", text: "问"),
                AskTurn(role: "spirit", text: "答"),
            ]
        )
        let detail = AskMapper.mapDetailContent(record)
        let spiritTurn = detail.turns.compactMap { turn -> AskDetailSpiritTurn? in
            if case let .spirit(spirit) = turn { return spirit }
            return nil
        }.first
        XCTAssertEqual(spiritTurn?.spiritPublicID, spiritID)
    }
}
