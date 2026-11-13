import SwiftUI

@MainActor
@Observable
final class FeedbackViewModel {
    private(set) var notice: String?
    private(set) var noticeIsDanger = false
    private(set) var isSubmitting = false

    var draft = ""

    private let service: any FeedbackServiceProtocol
    private let clientIDs: P16P20ClientIDStore?
    private let accountUserID: UUID?
    private var clientID: UUID?
    private var anchoredText: String?
    private var lastError: AppError?
    private var suppressDraftNoticeReset = false

    init(
        service: any FeedbackServiceProtocol,
        clientIDs: P16P20ClientIDStore?,
        accountUserID: UUID?
    ) {
        self.service = service
        self.clientIDs = clientIDs
        self.accountUserID = accountUserID
    }

    var countedLength: Int {
        FeedbackSubmissionRules.unicodeScalarCount(
            FeedbackSubmissionRules.normalizedText(draft)
        )
    }

    var canSubmit: Bool {
        !isSubmitting && FeedbackSubmissionRules.canSubmit(draft)
    }

    func noteDraftChanged() {
        if suppressDraftNoticeReset {
            suppressDraftNoticeReset = false
            return
        }
        notice = nil
    }

    func submit() {
        guard canSubmit else { return }
        let text = FeedbackSubmissionRules.normalizedText(draft)
        isSubmitting = true
        notice = nil
        Task {
            defer { isSubmitting = false }
            do {
                _ = try await send(text)
                suppressDraftNoticeReset = true
                draft = ""
                notice = String(localized: "收到了")
                noticeIsDanger = false
                lastError = nil
                anchoredText = nil
                try? await forgetClientID()
            } catch let error as AppError {
                lastError = error
                notice = message(for: error)
                noticeIsDanger = isModeration(error)
                if FeedbackSubmissionRules.clientIDDecision(after: error, textChanged: false) == .rotate {
                    try? await forgetClientID()
                }
            } catch {
                lastError = .networkUnavailable
                notice = String(localized: "连不上，再试一次")
                noticeIsDanger = false
            }
        }
    }

    private func send(_ text: String) async throws -> UUID {
        let id = try await clientIDForSubmission(text)
        do {
            return try await service.submit(clientID: id, text: text)
        } catch AppError.idempotencyInProgress {
            try await Task.sleep(for: FeedbackSubmissionRules.idempotencyRetryDelay)
            return try await service.submit(clientID: id, text: text)
        }
    }

    private func clientIDForSubmission(_ text: String) async throws -> UUID {
        if let lastError,
           FeedbackSubmissionRules.clientIDDecision(
            after: lastError,
            textChanged: anchoredText != text
           ) == .rotate {
            try await forgetClientID()
        }
        if let clientID {
            anchoredText = text
            return clientID
        }
        let created: UUID
        if let clientIDs, let accountUserID {
            created = try await clientIDs.clientID(
                for: P16P20ClientIDStore.feedbackKey,
                accountUserID: accountUserID
            )
        } else {
            created = UUID()
        }
        clientID = created
        anchoredText = text
        return created
    }

    private func forgetClientID() async throws {
        clientID = nil
        if let clientIDs, let accountUserID {
            try await clientIDs.forget(
                key: P16P20ClientIDStore.feedbackKey,
                accountUserID: accountUserID
            )
        }
    }

    private func isModeration(_ error: AppError) -> Bool {
        if case .moderationRejected = error { return true }
        return false
    }

    private func message(for error: AppError) -> String {
        switch error {
        case .moderationRejected:
            String(localized: "这句话不能发")
        case .invalidInput:
            String(localized: "字数需要在 1 到 1000 之间")
        case .rateLimited, .idempotencyInProgress:
            String(localized: "稍后再试一次")
        case .unauthenticated:
            String(localized: "需要重新连接")
        case .idempotencyConflict:
            String(localized: "没送出，再试一次")
        case .networkUnavailable, .timedOut:
            String(localized: "连不上，再试一次")
        default:
            String(localized: "连不上，再试一次")
        }
    }
}

struct FeedbackHostView: View {
    @Bindable var appState: AppState
    let onBack: () -> Void
    @State private var viewModel: FeedbackViewModel

    init(appState: AppState, onBack: @escaping () -> Void) {
        self.appState = appState
        self.onBack = onBack
        _viewModel = State(initialValue: appState.makeFeedbackViewModel())
    }

    var body: some View {
        FeedbackView(viewModel: viewModel, onBack: onBack)
    }
}

struct FeedbackView: View {
    @Bindable var viewModel: FeedbackViewModel
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            if let notice = viewModel.notice {
                Text(notice)
                    .kelinTypography(
                        KelinTypography.label,
                        color: viewModel.noticeIsDanger ? KelinColor.danger : KelinColor.accentWarm
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                    .accessibilityLabel(notice)
            }

            VStack(alignment: .leading, spacing: KelinSpacing.compact) {
                ZStack(alignment: .topLeading) {
                    if viewModel.draft.isEmpty {
                        Text(SettingsPresentationRules.feedbackPlaceholder())
                            .kelinTypography(KelinTypography.body, color: KelinColor.textSecondary)
                            .padding(.horizontal, KelinSpacing.standard + 4)
                            .padding(.vertical, KelinSpacing.standard + 8)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $viewModel.draft)
                        .scrollContentBackground(.hidden)
                        .font(KelinTypography.body.font)
                        .foregroundStyle(KelinColor.textPrimary)
                        .padding(KelinSpacing.standard)
                        .frame(minHeight: 160)
                        .onChange(of: viewModel.draft) {
                            viewModel.noteDraftChanged()
                        }
                }
                .background(KelinColor.surfaceSecondary)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))

                Text("\(viewModel.countedLength)/1000")
                    .kelinTypography(
                        KelinTypography.secondary,
                        color: viewModel.countedLength > FeedbackSubmissionRules.maxUnicodeScalars
                            ? KelinColor.danger
                            : KelinColor.textSecondary
                    )
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Spacer(minLength: 0)

                Button(action: viewModel.submit) {
                    Text(SettingsPresentationRules.feedbackSubmitTitle())
                        .font(KelinTypography.body.font.weight(.semibold))
                        .foregroundStyle(
                            viewModel.canSubmit
                                ? KelinColor.textPrimary
                                : KelinColor.textSecondary.opacity(0.6)
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: KelinSize.primaryButtonHeight)
                        .background(
                            viewModel.canSubmit ? KelinColor.accent : KelinColor.surfaceSecondary
                        )
                        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small))
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canSubmit)
            }
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.top, KelinSpacing.section)
            .padding(.bottom, KelinSpacing.standard)
        }
        .kelinScreenBackground()
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var header: some View {
        ZStack {
            Text(SettingsPresentationRules.feedbackTitle())
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .frame(maxWidth: .infinity)
                .allowsHitTesting(false)

            HStack(spacing: 0) {
                Button(action: onBack) {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 22, weight: .regular))
                        Text(String(localized: "设置"))
                            .font(.system(size: 16, weight: .regular))
                    }
                    .foregroundStyle(KelinColor.accent)
                    .frame(minHeight: KelinSize.minimumTouchTarget, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "返回设置"))

                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: SettingsLayout.headerHeight)
    }
}
