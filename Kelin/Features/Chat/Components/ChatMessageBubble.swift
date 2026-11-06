import SwiftUI
import WebKit

struct ChatMessageBubble: View {
    let message: ChatMessage
    var maxWidth: CGFloat = 290
    var speechDurationMs: Int?
    var isPlayingSpeech = false
    let onRetry: (() -> Void)?
    var onToggleSpeech: (() -> Void)?

    @State private var presentedLink: ChatLinkPage?

    var body: some View {
        VStack(alignment: message.role == .spirit ? .leading : .trailing, spacing: KelinSpacing.small) {
            bubble

            if let speechDurationMs, message.role == .spirit {
                ChatSpiritSpeechBar(
                    durationMs: speechDurationMs,
                    isPlaying: isPlayingSpeech,
                    onTap: { onToggleSpeech?() }
                )
            }

            if message.role == .user, message.status == .failed, let onRetry {
                Button(action: onRetry) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12, weight: .medium))
                        Text(String(localized: "发送失败，轻触重试"))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(KelinColor.danger)
                }
                .buttonStyle(.plain)
                .frame(minHeight: KelinSize.minimumTouchTarget, alignment: .trailing)
            }

            if message.role == .spirit, !message.sourceRefs.isEmpty {
                ForEach(message.sourceRefs) { reference in
                    ChatSourceRefPill(reference: reference)
                }
            }
        }
        .frame(maxWidth: maxWidth, alignment: message.role == .spirit ? .leading : .trailing)
        .sheet(item: $presentedLink) { page in
            ChatLinkSheet(url: page.url)
        }
    }

    private var bubble: some View {
        Text(ChatMessageText.attributed(from: message.content))
            .font(.system(size: 15))
            .foregroundStyle(KelinColor.textPrimary)
            .tint(KelinColor.accent)
            .environment(\.openURL, OpenURLAction { url in
                guard let page = ChatLinkPage(validating: url) else { return .discarded }
                presentedLink = page
                return .handled
            })
            .lineSpacing(6)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, KelinSpacing.standard)
            .padding(.vertical, ChatLayout.bubbleVerticalPadding)
            .background(message.role == .spirit ? KelinColor.surfacePrimary : KelinColor.accentSurface)
            .clipShape(bubbleShape)
            .overlay {
                if message.role == .spirit {
                    bubbleShape.stroke(Color.white.opacity(0.05), lineWidth: 1)
                }
            }
            .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
            .opacity(message.role == .user && message.status != .accepted ? 0.82 : 1)
            .accessibilityLabel(accessibilityText)
    }

    private var bubbleShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: message.role == .spirit ? KelinRadius.small : KelinRadius.standard,
            bottomLeadingRadius: KelinRadius.standard,
            bottomTrailingRadius: KelinRadius.standard,
            topTrailingRadius: message.role == .user ? KelinRadius.small : KelinRadius.standard
        )
    }

    private var accessibilityText: String {
        let spoken = String(ChatMessageText.attributed(from: message.content).characters)
        switch message.role {
        case .spirit:
            return String(localized: "精灵说：\(spoken)")
        case .user:
            switch message.status {
            case .failed:
                return String(localized: "发送失败：\(spoken)")
            case .queued, .sending:
                return String(localized: "发送中：\(spoken)")
            default:
                return String(localized: "你说：\(spoken)")
            }
        }
    }
}

private struct ChatLinkSheet: View {
    let url: URL

    @Environment(\.dismiss) private var dismiss
    @State private var isLoading = true
    @State private var didFail = false

    var body: some View {
        NavigationStack {
            ZStack {
                ChatWebView(url: url, isLoading: $isLoading, didFail: $didFail)
                    .opacity(didFail ? 0 : 1)

                if isLoading {
                    KelinLoadingDots()
                }

                if didFail {
                    Text(String(localized: "页面打不开"))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary)
                }
            }
            .kelinScreenBackground()
            .navigationTitle(String(localized: "详情"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "关闭")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

private struct ChatWebView: UIViewRepresentable {
    let url: URL
    @Binding var isLoading: Bool
    @Binding var didFail: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(isLoading: $isLoading, didFail: $didFail)
    }

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.navigationDelegate = context.coordinator
        view.allowsBackForwardNavigationGestures = true
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.load(URLRequest(url: url))
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.isLoading = $isLoading
        context.coordinator.didFail = $didFail
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var isLoading: Binding<Bool>
        var didFail: Binding<Bool>

        init(isLoading: Binding<Bool>, didFail: Binding<Bool>) {
            self.isLoading = isLoading
            self.didFail = didFail
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            isLoading.wrappedValue = true
            didFail.wrappedValue = false
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoading.wrappedValue = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            finishFailure(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            finishFailure(error)
        }

        private func finishFailure(_ error: Error) {
            let code = (error as NSError).code
            guard code != NSURLErrorCancelled else { return }
            isLoading.wrappedValue = false
            didFail.wrappedValue = true
        }
    }
}
