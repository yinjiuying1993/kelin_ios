import XCTest
@testable import Kelin

final class SpiritContractTests: XCTestCase {
    private let decoder = APIDecoding.makeJSONDecoder()
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    func testCreateSpiritRequestEncodesSnakeCaseFields() throws {
        let request = CreateSpiritRequest(
            clientID: UUID(uuidString: "00000000-0000-0000-0000-000000000021")!,
            egg: .warm,
            name: "未名",
            consents: sampleConsents()
        )

        let dto = SpiritMapper.mapRequest(request)
        let data = try encoder.encode(dto)
        let json = try XCTUnwrap(String(data: data, encoding: .utf8))

        XCTAssertTrue(json.contains("\"client_id\""))
        XCTAssertTrue(json.contains("\"ai_disclosure\""))
        XCTAssertTrue(json.contains("\"document_version\""))
        XCTAssertTrue(json.contains("\"explicitly_accepted\""))
        XCTAssertTrue(json.contains("\"warm\""))
    }

    func testCreateResultWithoutOnboardingStillMapsSpirit() throws {
        let json = """
        {
          "ok": true,
          "data": {
            "resource": {
              "type": "spirit",
              "id": "00000000-0000-0000-0000-000000000101",
              "version": 1
            },
            "patch": {
              "snapshot_version": 1,
              "spirit": {
                "id": "00000000-0000-0000-0000-000000000101",
                "name": "未名",
                "egg": "warm",
                "invite_code": "ABCD2345",
                "closeness": 65,
                "curiosity": 55,
                "sharpness": 35,
                "nocturnal": 40,
                "stubborn": 40,
                "hunger": 80,
                "energy": 80,
                "mood": 60,
                "bond": 0,
                "stage": "whelp",
                "status": "home",
                "version": 1,
                "hatched_at": "2026-10-12T03:00:00Z",
                "created_at": "2026-10-12T03:00:00Z"
              },
              "room": {
                "stage_image_key": "whelp_image",
                "primary_emotion_label": "平静",
                "letter_key": null,
                "text_status": "home",
                "status": "home"
              }
            }
          },
          "error": null,
          "request_id": "req-create-no-onboarding",
          "server_time": "2026-10-12T03:00:00Z"
        }
        """

        let envelope: APIEnvelope<MutationResultDTO> = try decode(json)
        let result = try SpiritMapper.mapCreateSpiritResult(try XCTUnwrap(envelope.data))

        XCTAssertEqual(result.spirit.egg, .warm)
        XCTAssertFalse(result.onboarding.required)
        XCTAssertNil(result.room?.letterKey)
        XCTAssertEqual(result.snapshotVersion, 1)
    }

    func testSuccessFixtureDecodesWarmColdWildTraits() throws {
        for egg in EggType.allCases {
            let envelope: APIEnvelope<MutationResultDTO> = try decode(
                P05CreateSpiritFixtures.successEnvelope(egg: egg)
            )

            let mutation = try XCTUnwrap(envelope.data)
            let result = try SpiritMapper.mapCreateSpiritResult(mutation)

            XCTAssertEqual(result.spirit.egg, egg)
            XCTAssertEqual(result.onboarding.step, 0)
            XCTAssertEqual(result.snapshotVersion, 1)
        }
    }

    func testErrorEnvelopeWithoutOkAndObjectDetailsDecodes() throws {
        let json = """
        {
          "data": null,
          "error": {
            "code": "INVALID_INPUT",
            "message": "validation failed",
            "retryable": false,
            "details": {
              "consents.data_notice.displayed": ["Input should be true"]
            }
          },
          "request_id": "req-invalid-displayed",
          "server_time": "2026-09-09T09:10:00.123Z"
        }
        """

        let envelope: APIEnvelope<MutationResultDTO> = try decode(json)

        XCTAssertFalse(envelope.ok)
        XCTAssertEqual(envelope.error?.code, "INVALID_INPUT")
        XCTAssertEqual(envelope.error?.details?["consents.data_notice.displayed"], "Input should be true")
        XCTAssertEqual(
            APIErrorMapper.map(try XCTUnwrap(envelope.error), requestID: envelope.requestID),
            .invalidInput(craftFieldKey: nil)
        )
    }

    func testBusinessErrorFixtureMapsToConflict() throws {
        let envelope: APIEnvelope<MutationResultDTO> = try decode(
            P05CreateSpiritFixtures.businessErrorEnvelope
        )

        XCTAssertFalse(envelope.ok)
        let errorPayload = try XCTUnwrap(envelope.error)
        XCTAssertEqual(
            APIErrorMapper.map(errorPayload, requestID: envelope.requestID),
            .conflict
        )
    }

    func testMissingRequiredFieldFailsDecoding() throws {
        XCTAssertThrowsError(
            try decode(P05CreateSpiritFixtures.missingRequiredFieldEnvelope) as APIEnvelope<MutationResultDTO>
        )
    }

    func testMockHatchServiceReturnsConfiguredEggTraits() async throws {
        let service = MockHatchService()
        await service.setMode(.success(.cold))

        let result = try await service.createSpirit(sampleCreateRequest(egg: .cold))

        XCTAssertEqual(result.spirit.egg, .cold)

        let requests = await service.recordedRequests()
        XCTAssertEqual(requests.count, 1)
        XCTAssertEqual(requests.first?.egg, .cold)
    }

    func testMockHatchServicePropagatesBusinessError() async throws {
        let service = MockHatchService()
        await service.setMode(.businessError(.conflict))

        do {
            _ = try await service.createSpirit(sampleCreateRequest(egg: .warm))
            XCTFail("Expected conflict")
        } catch let error as AppError {
            XCTAssertEqual(error, .conflict)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    private func decode<T: Decodable>(_ json: String) throws -> T {
        try decoder.decode(T.self, from: Data(json.utf8))
    }

    private func sampleConsents() -> CreateSpiritConsents {
        CreateSpiritConsents(
            aiDisclosure: .init(documentVersion: "2026-09", explicitlyAccepted: true),
            dataNotice: .init(documentVersion: "2026-09", displayed: true),
            userTerms: .init(documentVersion: "2026-09", displayed: true)
        )
    }

    private func sampleCreateRequest(egg: EggType) -> CreateSpiritRequest {
        CreateSpiritRequest(
            clientID: UUID(uuidString: "00000000-0000-0000-0000-000000000031")!,
            egg: egg,
            name: "未名",
            consents: sampleConsents()
        )
    }

}
