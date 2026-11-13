import Foundation

protocol OwnSpiritRemoteService: Sendable {
    func fetchMine() async throws -> OwnSpiritProfile
    func updateNickname(_ nickname: String) async throws -> OwnSpiritProfile
    func uploadAvatar(_ jpeg: Data) async throws -> OwnSpiritProfile
    func restoreDefaultAvatar() async throws -> OwnSpiritProfile
}

actor APIOwnSpiritService: OwnSpiritRemoteService {
    private let client: any APIClientProtocol

    init(client: any APIClientProtocol) {
        self.client = client
    }

    func fetchMine() async throws -> OwnSpiritProfile {
        let dto = try await client.send(.ownSpirit(), responseType: OwnSpiritProfileDTO.self)
        return SpiritChatMapper.mapOwn(dto)
    }

    func updateNickname(_ nickname: String) async throws -> OwnSpiritProfile {
        let body = try APIDecoding.encodeBody(SpiritNicknameRequestDTO(nickname: nickname))
        let dto = try await client.send(
            .updateSpiritNickname(body: body),
            responseType: OwnSpiritProfileDTO.self
        )
        return SpiritChatMapper.mapOwn(dto)
    }

    func uploadAvatar(_ jpeg: Data) async throws -> OwnSpiritProfile {
        let body = try APIDecoding.encodeBody(
            SpiritAvatarUploadRequestDTO(contentBase64: jpeg.base64EncodedString())
        )
        let dto = try await client.send(
            .uploadSpiritAvatar(body: body),
            responseType: OwnSpiritProfileDTO.self
        )
        return SpiritChatMapper.mapOwn(dto)
    }

    func restoreDefaultAvatar() async throws -> OwnSpiritProfile {
        let dto = try await client.send(
            .restoreDefaultSpiritAvatar(),
            responseType: OwnSpiritProfileDTO.self
        )
        return SpiritChatMapper.mapOwn(dto)
    }
}
