import Foundation

enum OnboardingCompleteMapper {
    static func map(_ dto: MutationResultDTO) throws -> OnboardingCompleteResult {
        guard let onboardingDTO = dto.patch.onboarding else {
            throw AppError.decoding
        }

        return OnboardingCompleteResult(
            onboarding: BootstrapMapper.mapOnboarding(onboardingDTO),
            room: try BootstrapMapper.mapRoom(dto.patch.room),
            snapshotVersion: dto.patch.snapshotVersion
        )
    }
}
