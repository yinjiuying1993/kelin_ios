import Foundation

enum SpiritMapper {
    static func mapCreateSpiritResult(_ dto: MutationResultDTO) throws -> CreateSpiritResult {
        guard dto.resource.type == "spirit" else {
            throw AppError.decoding
        }

        guard let spiritDTO = dto.patch.spirit else {
            throw AppError.decoding
        }

        let spirit = try mapSpirit(
            spiritDTO,
            preferences: dto.patch.preferences ?? defaultPreferences()
        )
        let onboarding = dto.patch.onboarding.map(mapOnboarding) ?? OnboardingState(
            required: false,
            step: 0,
            totalSteps: 0,
            completedAt: nil
        )

        return CreateSpiritResult(
            spirit: spirit,
            onboarding: onboarding,
            snapshotVersion: dto.patch.snapshotVersion,
            room: try BootstrapMapper.mapRoom(dto.patch.room)
        )
    }

    static func mapSpirit(
        _ dto: SpiritDTO,
        preferences: PreferencesDTO
    ) throws -> Spirit {
        guard let egg = EggType(rawValue: dto.egg) else {
            throw AppError.decoding
        }
        guard let stage = SpiritStage(rawValue: dto.stage) else {
            throw AppError.decoding
        }
        guard let status = SpiritStatus(rawValue: dto.status) else {
            throw AppError.decoding
        }

        let timestamp = dto.lastInteractAt ?? dto.updatedAt ?? dto.createdAt

        return Spirit(
            id: dto.id,
            userID: dto.userID ?? UUID(uuidString: "00000000-0000-0000-0000-000000000000")!,
            name: dto.name,
            egg: egg,
            inviteCode: dto.inviteCode,
            stage: stage,
            status: status,
            preferences: mapPreferences(preferences),
            awayUntil: dto.awayUntil,
            studyUntil: dto.studyUntil,
            lastInteractAt: timestamp,
            createdAt: dto.createdAt,
            updatedAt: dto.updatedAt ?? dto.createdAt,
            version: dto.version
        )
    }

    static func mapRequest(_ input: CreateSpiritRequest) -> CreateSpiritRequestDTO {
        CreateSpiritRequestDTO(
            clientID: input.clientID,
            egg: input.egg.rawValue,
            name: input.name,
            consents: CreateSpiritConsentsDTO(
                aiDisclosure: ConsentAcceptanceDTO(
                    documentVersion: input.consents.aiDisclosure.documentVersion,
                    explicitlyAccepted: input.consents.aiDisclosure.explicitlyAccepted
                ),
                dataNotice: ConsentDisplayedDTO(
                    documentVersion: input.consents.dataNotice.documentVersion,
                    displayed: input.consents.dataNotice.displayed
                ),
                userTerms: ConsentDisplayedDTO(
                    documentVersion: input.consents.userTerms.documentVersion,
                    displayed: input.consents.userTerms.displayed
                )
            )
        )
    }

    private static func mapOnboarding(_ dto: OnboardingDTO) -> OnboardingState {
        OnboardingState(
            required: dto.required,
            step: dto.step,
            totalSteps: dto.totalSteps,
            completedAt: dto.completedAt
        )
    }

    private static func mapPreferences(_ dto: PreferencesDTO) -> SpiritPreferences {
        SpiritPreferences(
            ttsOn: dto.ttsOn,
            pushOn: false,
            visitOn: dto.visitOn,
            dndStart: "23:00",
            dndEnd: "08:00",
            timezone: dto.timezone,
            defaultCity: dto.defaultCity,
            locationWeatherOn: dto.locationWeatherOn,
            remoteSearchOn: dto.remoteSearchOn
        )
    }

    private static func defaultPreferences() -> PreferencesDTO {
        PreferencesDTO(
            ttsOn: false,
            visitOn: true,
            timezone: "Asia/Shanghai",
            defaultCity: nil,
            locationWeatherOn: false,
            remoteSearchOn: true
        )
    }
}

struct CreateSpiritRequest: Equatable, Sendable {
    let clientID: UUID
    let egg: EggType
    let name: String
    let consents: CreateSpiritConsents
}
