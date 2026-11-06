import Foundation

@MainActor
@Observable
final class CraftSelfTestViewModel {
    let context: CraftSelfTestContext

    private(set) var messages: [CraftSelfTestMessage] = []
    private(set) var isStarting = false
    private(set) var isSending = false
    private(set) var statusMessage: String?
    private(set) var inputDisabled = false

    private var ticket: UUID?
    private var expiresAt: Date?

    private let craftService: any CraftServiceProtocol
    private var isOffline: Bool

    init(
        context: CraftSelfTestContext,
        craftService: any CraftServiceProtocol,
        isOffline: Bool
    ) {
        self.context = context
        self.craftService = craftService
        self.isOffline = isOffline
    }

    var canSend: Bool {
        !isSending && !isStarting && !inputDisabled
    }

    func applyEnvironment(isOffline: Bool) {
        self.isOffline = isOffline
    }

    func bootstrapIfNeeded() async {
        guard messages.isEmpty else { return }
        messages = context.initialMessages()
        guard context.usesRemoteSelfTest else { return }

        guard let craftID = context.craftID else {
            statusMessage = String(localized: "请先把本事生成为技能，再来自测。")
            inputDisabled = true
            return
        }

        if isOffline {
            statusMessage = ErrorCopy.app(.networkUnavailable).message
            inputDisabled = true
            return
        }

        await startSession(craftID: craftID)
    }

    func sendTurn(_ rawText: String) async {
        guard canSend else { return }

        let text: String
        do {
            text = try CraftSelfTestRules.normalizedTurnText(rawText)
        } catch {
            statusMessage = ErrorCopy.app(.invalidInput(craftFieldKey: nil)).message
            return
        }

        statusMessage = nil
        messages.append(.userLive(id: UUID(), text: text))

        if context.usesRemoteSelfTest {
            await sendRemoteTurn(text: text)
        } else {
            await sendLocalTurn(text: text)
        }
    }

    func resetConversation() async {
        messages = [.greeting(spiritName: context.spiritName, quickPrompts: context.quickPrompts)]
        statusMessage = nil
        inputDisabled = false
        ticket = nil
        expiresAt = nil

        if context.usesRemoteSelfTest, let craftID = context.craftID, !isOffline {
            await startSession(craftID: craftID)
        }
    }

    private func sendLocalTurn(text: String) async {
        isSending = true
        defer { isSending = false }
        try? await Task.sleep(for: .milliseconds(450))
        messages.append(CraftSelfTestMockReplies.reply(for: context, userText: text))
    }

    private func sendRemoteTurn(text: String) async {
        guard let ticket else {
            if context.craftID == nil {
                statusMessage = String(localized: "请先把本事生成为技能，再来自测。")
            } else {
                statusMessage = String(localized: "自测凭证无效，请清空重测或返回后重新开始。")
            }
            inputDisabled = true
            return
        }

        isSending = true
        defer { isSending = false }

        do {
            let reply = try await craftService.sendSelfTestTurn(ticket: ticket, text: text)
            messages.append(.spiritReply(spiritName: context.spiritName, body: reply))
        } catch AppError.notFound {
            markTicketExpired()
        } catch let error as AppError {
            statusMessage = ErrorCopy.app(error).message
        } catch {
            statusMessage = ErrorCopy.app(.unknown(requestID: "")).message
        }
    }

    private func startSession(craftID: UUID) async {
        isStarting = true
        statusMessage = nil
        defer { isStarting = false }

        do {
            let session = try await craftService.startSelfTest(craftID: craftID)
            ticket = session.ticket
            expiresAt = session.expiresAt
            inputDisabled = false
        } catch AppError.notFound {
            markTicketExpired()
        } catch let error as AppError {
            statusMessage = ErrorCopy.app(error).message
            inputDisabled = true
        } catch {
            statusMessage = ErrorCopy.app(.unknown(requestID: "")).message
            inputDisabled = true
        }
    }

    private func markTicketExpired() {
        ticket = nil
        expiresAt = nil
        statusMessage = String(localized: "自测凭证已过期，请清空重测或返回后重新开始。")
        inputDisabled = true
    }
}
