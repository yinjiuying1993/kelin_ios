import XCTest
@testable import Kelin

@MainActor
final class WizardIsolationTests: XCTestCase {
    func testFourKindsKeepSeparateClientIDsAndListKinds() async {
        let service = IsolationWizardService()
        let peach = WizardPeachViewModel(service: service)
        let ziwei = WizardPeachViewModel(service: service, kind: .ziwei)
        let divination = WizardDivinationViewModel(service: service)
        let tarot = WizardTarotViewModel(service: service)

        fillBirth(peach)
        fillBirth(ziwei)
        divination.firstText = "8"
        divination.secondText = "16"
        divination.questionText = "问一下"
        tarot.questionText = "问一下"

        let peachRequest = peach.prepareSubmission()
        let ziweiRequest = ziwei.prepareSubmission()
        let divinationRequest = divination.prepareSubmission()
        let tarotRequest = tarot.prepareSubmission()

        XCTAssertNotNil(peachRequest)
        XCTAssertNotNil(ziweiRequest)
        XCTAssertNotNil(divinationRequest)
        XCTAssertNotNil(tarotRequest)

        let ids = [
            peachRequest!.clientID,
            ziweiRequest!.clientID,
            divinationRequest!.clientID,
            tarotRequest!.clientID
        ]
        XCTAssertEqual(Set(ids).count, 4)
        XCTAssertEqual(peach.readingKind, .peachBlossom)
        XCTAssertEqual(ziwei.readingKind, .ziwei)

        _ = await peach.submit(peachRequest!)
        _ = await ziwei.submit(ziweiRequest!)
        _ = await divination.submit(divinationRequest!)
        _ = await tarot.submit(tarotRequest!)

        let createKinds = await service.createKinds
        XCTAssertEqual(createKinds, [.peachBlossom, .ziwei, .divination, .tarot])
        let createIDs = await service.createClientIDs
        XCTAssertEqual(Set(createIDs).count, 4)
        XCTAssertEqual(createIDs, ids)

        await peach.loadInitial()
        await ziwei.loadInitial()
        await divination.loadInitial()
        await tarot.loadInitial()

        let listKinds = await service.listKinds
        XCTAssertEqual(listKinds, [.peachBlossom, .ziwei, .divination, .tarot])
        XCTAssertTrue(peach.items.allSatisfy { $0.kind == .peachBlossom })
        XCTAssertTrue(ziwei.items.allSatisfy { $0.kind == .ziwei })
        XCTAssertTrue(divination.items.allSatisfy { $0.kind == .divination })
        XCTAssertTrue(tarot.items.allSatisfy { $0.kind == .tarot })
    }

    func testDetailNotFoundDoesNotProbeAnotherID() async {
        let service = IsolationWizardService()
        await service.setDetailError(.notFound)
        let peach = WizardPeachViewModel(service: service)
        let missing = UUID(uuidString: "00000000-0000-4000-8000-0000000000aa")!
        do {
            _ = try await peach.loadDetail(id: missing)
            XCTFail("expected notFound")
        } catch let error as AppError {
            XCTAssertEqual(error, .notFound)
        } catch {
            XCTFail("unexpected error \(error)")
        }
        let detailIDs = await service.detailIDs
        XCTAssertEqual(detailIDs, [missing])
        XCTAssertEqual(detailIDs.count, 1)
    }

    private func fillBirth(_ model: WizardPeachViewModel) {
        model.yearText = "1998"
        model.monthText = "3"
        model.dayText = "21"
        model.hour = 12
        model.calendarType = .solar
        model.gender = .female
        model.isLeapMonth = false
    }
}

private actor IsolationWizardService: WizardRemoteService {
    private(set) var createKinds: [WizardReadingKind] = []
    private(set) var createClientIDs: [UUID] = []
    private(set) var listKinds: [WizardReadingKind] = []
    private(set) var detailIDs: [UUID] = []
    private var detailError: AppError = .notFound

    func setDetailError(_ error: AppError) {
        detailError = error
    }

    func createPeachBlossom(_ request: WizardBirthChartRequest) async throws -> WizardPeachBlossomReading {
        createKinds.append(.peachBlossom)
        createClientIDs.append(request.clientID)
        throw AppError.networkUnavailable
    }

    func createZiwei(_ request: WizardBirthChartRequest) async throws -> WizardZiweiReading {
        createKinds.append(.ziwei)
        createClientIDs.append(request.clientID)
        throw AppError.networkUnavailable
    }

    func createDivination(
        clientID: UUID,
        numbers: [Int],
        question: String
    ) async throws -> WizardDivinationReading {
        _ = numbers
        _ = question
        createKinds.append(.divination)
        createClientIDs.append(clientID)
        throw AppError.networkUnavailable
    }

    func createTarot(clientID: UUID, question: String) async throws -> WizardTarotReading {
        _ = question
        createKinds.append(.tarot)
        createClientIDs.append(clientID)
        throw AppError.networkUnavailable
    }

    func listReadings(
        kind: WizardReadingKind,
        cursor: String?,
        limit: Int
    ) async throws -> WizardReadingListPage {
        _ = cursor
        _ = limit
        listKinds.append(kind)
        let id = UUID()
        return WizardReadingListPage(
            items: [
                WizardReadingListItem(
                    id: id,
                    kind: kind,
                    createdAt: Date(timeIntervalSince1970: 0),
                    summary: "summary"
                )
            ],
            nextCursor: nil,
            hasMore: false
        )
    }

    func readingDetail(
        id: UUID,
        kind: WizardReadingKind
    ) async throws -> WizardReadingDetail {
        _ = kind
        detailIDs.append(id)
        throw detailError
    }
}
