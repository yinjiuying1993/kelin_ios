import Foundation

enum BootstrapMapper {
    static func map(_ envelope: APIEnvelope<BootstrapDataDTO>) throws -> BootstrapSnapshot {
        guard envelope.ok, let data = envelope.data else {
            if let errorPayload = envelope.error {
                throw APIErrorMapper.map(errorPayload, requestID: envelope.requestID)
            }
            throw AppError.decoding
        }

        return try map(data, serverTime: envelope.serverTime)
    }

    static func map(_ dto: BootstrapDataDTO, serverTime: Date) throws -> BootstrapSnapshot {
        let spirit = try dto.spirit.map { spiritDTO in
            try SpiritMapper.mapSpirit(
                spiritDTO,
                preferences: spiritDTO.preferences ?? defaultPreferences()
            )
        }

        let room = try mapRoom(dto.room)
        if spirit != nil && room == nil {
            throw AppError.decoding
        }

        return BootstrapSnapshot(
            schemaVersion: dto.schemaVersion,
            snapshotVersion: dto.snapshotVersion,
            apiVersion: dto.apiVersion,
            spirit: spirit,
            room: room,
            onboarding: dto.onboarding.map(mapOnboarding) ?? OnboardingState(
                required: false,
                step: 0,
                totalSteps: 0,
                completedAt: nil
            ),
            latestMemories: try dto.latestMemories.map(mapMemory),
            unreadPostcards: dto.unreadPostcards.map(mapPostcard),
            quotas: dto.quotas.compactMap(mapQuota),
            featureFlags: mapFeatureFlags(dto.featureFlags),
            serverTime: serverTime
        )
    }

    static func mapRoom(_ dto: RoomSnapshotDTO?) throws -> RoomSnapshot? {
        guard let dto else { return nil }
        guard let status = SpiritStatus(rawValue: dto.status) else {
            throw AppError.decoding
        }
        return RoomSnapshot(
            stageImageKey: dto.stageImageKey,
            letterKey: dto.letterKey,
            textStatus: dto.textStatus,
            status: status
        )
    }

    static func mapOnboarding(_ dto: OnboardingDTO) -> OnboardingState {
        OnboardingState(
            required: dto.required,
            step: dto.step,
            totalSteps: dto.totalSteps,
            completedAt: dto.completedAt
        )
    }

    static func mapMemory(_ dto: MemorySummaryDTO) throws -> MemorySummary {
        try V1PublicContract.requireMemoryType(dto.type)
        try V1PublicContract.requireMemoryStatus(dto.status)
        return MemorySummary(
            id: dto.id,
            type: dto.type,
            summary: dto.summary,
            status: dto.status,
            createdAt: dto.createdAt,
            version: dto.version,
            tags: dto.tags,
            salience: dto.salience,
            confidence: dto.confidence
        )
    }

    private static func mapPostcard(_ dto: PostcardSummaryDTO) -> PostcardSummary {
        PostcardSummary(
            id: dto.id,
            text: dto.text,
            createdAt: dto.createdAt
        )
    }

    static func mapQuota(_ dto: QuotaEntryDTO) -> QuotaEntry? {
        guard let capability = QuotaKind(rawValue: dto.capability) else {
            return nil
        }

        return QuotaEntry(
            capability: capability,
            used: dto.used,
            limit: dto.limit,
            resetAt: dto.resetAt
        )
    }

    private static func mapFeatureFlags(_ dto: FeatureFlagsDTO) -> FeatureFlags {
        FeatureFlags(remoteSearch: dto.remoteSearch)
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
