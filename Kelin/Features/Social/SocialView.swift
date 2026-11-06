import AVFoundation
import SwiftUI
import UIKit

struct SocialView: View {
    @Bindable var viewModel: SocialViewModel
    let onBack: () -> Void

    @State private var lane = FootprintLane.inbound
    @State private var showsManage = false
    @State private var showsLetterCard = false
    @State private var showsReplyCard = false
    @State private var replyRecipientName = ""
    @State private var replyRecipientStage: String?
    @State private var pulse = false
    @State private var expandedVisitIDs: Set<String> = []
    @State private var loadingReplyIDs: Set<String> = []
    @State private var voicePlayer: AVPlayer?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    segment
                    outgoingCapsule
                    cards
                    footerNote
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.small)
                .padding(.bottom, KelinSpacing.section)
            }
            .scrollIndicators(.hidden)

            if viewModel.isOffline {
                offlineBanner
            }
            if let bannerMessage = viewModel.bannerMessage {
                Text(bannerMessage)
                    .kelinTypography(KelinTypography.label, color: KelinColor.accentWarm)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, KelinSpacing.pageHorizontal)
                    .padding(.bottom, KelinSpacing.small)
                    .accessibilityLabel(bannerMessage)
            }
        }
        .background { pageBackground }
        .kelinConstrainedContentWidth()
        .safeAreaPadding(.bottom, KelinSpacing.small)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onChange(of: lane) { _, newLane in
            guard viewModel.usesRemoteSocialAPI else { return }
            Task { await viewModel.reloadVisitLane(newLane) }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .alert(
            SocialPresentationRules.unfriendTitle(),
            isPresented: $viewModel.showsUnfriendConfirm
        ) {
            Button(String(localized: "取消"), role: .cancel) {}
            Button(SocialPresentationRules.unfriendAction(), role: .destructive) {
                viewModel.confirmUnfriend()
            }
        } message: {
            Text(SocialPresentationRules.unfriendMessage())
        }
        .navigationDestination(isPresented: $showsLetterCard) {
            LetterCardView(viewModel: viewModel)
        }
        .navigationDestination(isPresented: $showsReplyCard) {
            ReplyCardView(
                viewModel: viewModel,
                recipientName: replyRecipientName,
                recipientStage: replyRecipientStage
            )
        }
        .sheet(isPresented: $viewModel.showsVisitDetail) {
            if let detail = viewModel.visitDetail {
                VisitDetailSheet(detail: detail)
            }
        }
        .sheet(isPresented: $showsManage) {
            manageSheet
        }
        .sheet(isPresented: $viewModel.showsAddFriend) {
            addFriendSheet
        }
        .sheet(
            isPresented: Binding(
                get: { viewModel.selectedPostcardID != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.selectedPostcardID = nil
                    }
                }
            )
        ) {
            if let postcard = viewModel.selectedPostcard {
                postcardDetail(postcard)
            }
        }
    }

    private var visibleCards: [FootprintVisitCard] {
        if viewModel.usesRemoteSocialAPI {
            return lane == .inbound ? viewModel.inboundVisits : viewModel.outboundVisits
        }
        return lane == .inbound ? SocialDraftFixtures.inboundVisits : SocialDraftFixtures.outboundVisits
    }

    private var header: some View {
        ZStack {
            HStack(spacing: 8) {
                Circle()
                    .fill(KelinColor.accent)
                    .frame(width: 8, height: 8)
                    .opacity(reduceMotion || !pulse ? 1 : 0.35)
                    .accessibilityHidden(true)
                Text(SocialPresentationRules.screenTitle())
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            HStack {
                Button(action: onBack) {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .medium))
                        Text(String(localized: "房间"))
                            .kelinTypography(KelinTypography.secondary)
                    }
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(minHeight: KelinSize.minimumTouchTarget, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "返回房间"))

                Spacer(minLength: 0)

                Button {
                    showsManage = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(width: 32, height: 32)
                        .background(KelinColor.surfaceSecondary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "往来设置"))
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
    }

    private var segment: some View {
        HStack(spacing: 0) {
            segmentButton(
                title: SocialPresentationRules.inboundTabTitle(),
                lane: .inbound,
                showsPulse: visibleHasUnread || !viewModel.usesRemoteSocialAPI
            )
            segmentButton(
                title: SocialPresentationRules.outboundTabTitle(),
                lane: .outbound,
                showsPulse: false
            )
        }
        .padding(4)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .padding(.bottom, KelinSpacing.standard)
    }

    private var visibleHasUnread: Bool {
        viewModel.postcards.contains(where: \.isUnread)
    }

    private func segmentButton(title: String, lane target: FootprintLane, showsPulse: Bool) -> some View {
        let selected = lane == target
        return Button {
            lane = target
        } label: {
            HStack(spacing: 6) {
                if selected, showsPulse {
                    Circle()
                        .fill(KelinColor.accent)
                        .frame(width: 6, height: 6)
                        .opacity(reduceMotion || !pulse ? 1 : 0.35)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(selected ? KelinColor.textPrimary : KelinColor.textSecondary)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 36)
            .background(selected ? KelinColor.accentSurface : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var outgoingCapsule: some View {
        HStack(spacing: KelinSpacing.compact) {
            Image(systemName: "envelope.badge")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(KelinColor.accent)
                .frame(width: 40, height: 40)
                .background(KelinColor.accentSurface.opacity(0.7))
                .clipShape(Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(SocialPresentationRules.outgoingCardTitle())
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
                    .lineLimit(1)
                Text(SocialPresentationRules.outgoingCardSubtitle())
                    .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary.opacity(0.8))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                showsLetterCard = true
            } label: {
                HStack(spacing: 1) {
                    Text(SocialPresentationRules.writeCardTitle())
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.accent)
                .padding(.horizontal, 12)
                .frame(minHeight: 32)
                .background(KelinColor.surfaceSecondary)
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SocialPresentationRules.writeCardTitle())
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .padding(.bottom, 20)
    }

    @ViewBuilder
    private var cards: some View {
        if visibleCards.isEmpty {
            emptyVisitsCard
        } else {
            VStack(spacing: 14) {
                ForEach(visibleCards) { card in
                    FootprintVisitCardView(
                        card: card,
                        pulse: pulse,
                        reduceMotion: reduceMotion,
                        isExpanded: expandedVisitIDs.contains(card.id),
                        isLoadingReply: loadingReplyIDs.contains(card.id),
                        onReply: { openReply(name: card.title, stage: card.stage, cardID: card.postcardID) },
                        onOpen: { openVisit(card) },
                        onPlayVoice: playVisitVoice
                    )
                }
            }
        }
    }

    private var emptyVisitsCard: some View {
        VStack(spacing: KelinSpacing.compact) {
            Image(systemName: lane == .inbound ? "figure.walk" : "location")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(KelinColor.accent.opacity(0.85))
                .frame(width: 48, height: 48)
                .background(KelinColor.accentSurface.opacity(0.8))
                .clipShape(Circle())
                .accessibilityHidden(true)

            Text(
                lane == .inbound
                    ? SocialPresentationRules.emptyFootprintsTitle()
                    : String(localized: "它还没有出门")
            )
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(KelinColor.textPrimary)
            .multilineTextAlignment(.center)

            Text(
                lane == .inbound
                    ? SocialPresentationRules.emptyFootprintsBody()
                    : String(localized: "下次出游回来，会把寄出的卡片和回声留在这里。")
            )
            .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, KelinSpacing.standard)
        .padding(.vertical, 36)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var footerNote: some View {
        VStack(spacing: 8) {
            Capsule()
                .fill(KelinColor.surfaceSecondary)
                .frame(width: 16, height: 2)
            Text(SocialPresentationRules.footprintFooter())
                .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary.opacity(0.5))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 28)
        .padding(.bottom, KelinSpacing.small)
    }

    private var manageSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KelinSpacing.section) {
                    if !viewModel.usesRemoteSocialAPI {
                        Text(String(localized: "社交接口尚未开通，这一页先按稿展示"))
                            .kelinTypography(KelinTypography.label, color: KelinColor.accentWarm)
                    }
                    inviteCard
                    friendsSection
                    visitToggleCard
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.vertical, KelinSpacing.section)
            }
            .scrollIndicators(.hidden)
            .kelinScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top) {
                HStack {
                    Text(SocialPresentationRules.screenTitle())
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                    Spacer()
                    Button(String(localized: "完成")) {
                        showsManage = false
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(KelinColor.accent)
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .frame(minHeight: KelinSize.minimumTouchTarget)
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var inviteCard: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.standard) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(SocialPresentationRules.inviteLabel())
                        .kelinTypography(KelinTypography.label, color: KelinColor.textSecondary)
                    Text(viewModel.inviteCode)
                        .font(.system(size: 17, weight: .semibold, design: .monospaced))
                        .foregroundStyle(KelinColor.textPrimary)
                        .tracking(4)
                        .accessibilityLabel(SocialPresentationRules.inviteLabel())
                        .accessibilityValue(viewModel.inviteCode)
                }
                Spacer()
                Image(systemName: "qrcode")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(KelinColor.primaryTint)
                    .frame(width: 40, height: 40)
                    .background(KelinColor.accentSurface)
                    .clipShape(Circle())
                    .accessibilityHidden(true)
            }

            HStack(spacing: KelinSpacing.small) {
                Button(action: copyInviteCode) {
                    Label(
                        viewModel.copiedInviteCode ? String(localized: "已复制") : String(localized: "复制"),
                        systemImage: "doc.on.doc"
                    )
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: KelinSize.secondaryButtonHeight)
                    .background(KelinColor.accent)
                    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "复制邀请码"))

                ShareLink(item: viewModel.inviteCode) {
                    Label(String(localized: "分享"), systemImage: "square.and.arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: KelinSize.secondaryButtonHeight)
                        .background(KelinColor.surfaceSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                }
                .accessibilityLabel(String(localized: "分享邀请码"))
            }

            Button {
                viewModel.showsAddFriend = true
            } label: {
                Text(SocialDraftFixtures.enterFriendCodeTitle)
                    .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: KelinSize.minimumTouchTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(SocialDraftFixtures.enterFriendCodeTitle)
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: SocialLayout.cardRadius, style: .continuous))
    }

    private var friendsSection: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.compact) {
            HStack {
                Text(SocialDraftFixtures.friendsSectionTitle)
                    .kelinTypography(KelinTypography.label, color: KelinColor.textSecondary)
                Spacer()
                if let note = viewModel.friendsSectionNote {
                    Text(note)
                        .kelinTypography(KelinTypography.label, color: KelinColor.textSecondary)
                        .multilineTextAlignment(.trailing)
                }
            }

            VStack(spacing: KelinSpacing.small) {
                ForEach(viewModel.visiblePeers) { peer in
                    peerRow(peer)
                }
            }
        }
    }

    private func peerRow(_ peer: SocialPeerFixture) -> some View {
        Button {
            viewModel.selectPeer(peer)
        } label: {
            HStack(spacing: KelinSpacing.compact) {
                Image(systemName: peer.symbol)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(tint(for: peer.tint))
                    .frame(width: 36, height: 36)
                    .background(peer.kind == .friend ? KelinColor.accentSurface : KelinColor.surfaceSecondary)
                    .clipShape(Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(peer.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                    if !peer.subtitle.isEmpty {
                        Text(peer.subtitle)
                            .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if peer.kind == .friend {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, KelinSpacing.standard)
            .frame(minHeight: 60)
            .background(KelinColor.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(peer.kind != .friend)
        .accessibilityLabel(peer.title)
    }

    private var visitToggleCard: some View {
        HStack(alignment: .center, spacing: KelinSpacing.compact) {
            VStack(alignment: .leading, spacing: 4) {
                Text(SocialDraftFixtures.allowVisitsTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                Text(viewModel.visitHint)
                    .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            Toggle("", isOn: Binding(
                get: { viewModel.visitEnabled },
                set: { viewModel.setVisitEnabled($0) }
            ))
            .labelsHidden()
            .tint(KelinColor.accent)
            .accessibilityLabel(SocialDraftFixtures.allowVisitsTitle)
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private func openVisit(_ card: FootprintVisitCard) {
        if card.expandsReply {
            toggleOutboundReply(card)
            return
        }
        guard card.lane != .inbound || card.statusLine == nil else { return }
        guard let postcardID = card.postcardID else { return }
        if viewModel.usesRemoteSocialAPI {
            Task { await viewModel.openVisitCard(postcardID) }
        } else {
            viewModel.openPostcard(postcardID)
        }
    }

    private func toggleOutboundReply(_ card: FootprintVisitCard) {
        if loadingReplyIDs.contains(card.id) { return }
        if expandedVisitIDs.contains(card.id) {
            setExpanded(card.id, false)
            return
        }
        let ready = card.echoBody?.isEmpty == false || card.replyVoice != nil || card.replyToken != nil
        guard !ready, let postcardID = card.postcardID, viewModel.usesRemoteSocialAPI else {
            setExpanded(card.id, true)
            return
        }
        loadingReplyIDs.insert(card.id)
        Task {
            let loaded = await viewModel.loadOutboundReply(id: postcardID)
            loadingReplyIDs.remove(card.id)
            if loaded {
                setExpanded(card.id, true)
            }
        }
    }

    private func setExpanded(_ id: String, _ expanded: Bool) {
        let change = {
            if expanded {
                expandedVisitIDs.insert(id)
            } else {
                expandedVisitIDs.remove(id)
            }
        }
        if reduceMotion {
            change()
        } else {
            withAnimation(.easeInOut(duration: 0.2), change)
        }
    }

    private func openReply(name: String, stage: String?, cardID: UUID?) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        replyRecipientName = trimmed.isEmpty ? String(localized: "来访的灵") : trimmed
        replyRecipientStage = stage
        viewModel.prepareReply(for: replyRecipientName)
        showsReplyCard = true
        if let cardID {
            Task { await viewModel.beginReply(cardID: cardID) }
        }
    }

    private func postcardDetail(_ postcard: SocialPostcardFixture) -> some View {
        NavigationStack {
            FootprintVisitCardView(
                card: FootprintVisitCard(postcard: postcard),
                pulse: false,
                reduceMotion: true,
                onReply: {
                    let name = postcard.senderTitle
                    let stage = postcard.stageTitle
                    viewModel.selectedPostcardID = nil
                    openReply(name: name, stage: stage, cardID: postcard.id)
                },
                onOpen: {}
            )
            .padding(KelinSpacing.pageHorizontal)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .kelinScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
        }
        .presentationDetents([.medium, .large])
    }

    private var addFriendSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: KelinSpacing.section) {
                Text(SocialDraftFixtures.enterFriendCodeTitle)
                    .kelinTypography(KelinTypography.pageTitle)

                TextField(String(localized: "好友邀请码"), text: $viewModel.draftInviteCode)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.system(size: 20, weight: .semibold, design: .monospaced))
                    .padding(KelinSpacing.standard)
                    .frame(minHeight: KelinSize.inputMinimumHeight)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
                    .accessibilityLabel(String(localized: "好友邀请码"))

                Button(String(localized: "加入"), action: viewModel.submitFriendCode)
                    .buttonStyle(.kelinPrimary)

                Button(String(localized: "取消")) {
                    viewModel.showsAddFriend = false
                    viewModel.draftInviteCode = ""
                }
                .buttonStyle(.kelinSecondary)

                Spacer()
            }
            .padding(KelinSpacing.pageHorizontal)
            .kelinScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
        }
        .presentationDetents([.medium])
    }

    private var offlineBanner: some View {
        Text(String(localized: "连不上，房间还在"))
            .kelinTypography(KelinTypography.label, color: KelinColor.accentWarm)
            .frame(maxWidth: .infinity)
            .padding(.vertical, KelinSpacing.small)
            .background(KelinColor.surfaceSecondary.opacity(0.72))
    }

    private var pageBackground: some View {
        KelinColor.backgroundBase
            .ignoresSafeArea()
            .overlay {
                RadialGradient(
                    colors: [KelinColor.backgroundCenter, KelinColor.backgroundBase],
                    center: UnitPoint(x: 0.5, y: 0.18),
                    startRadius: 0,
                    endRadius: 520
                )
                .ignoresSafeArea()
            }
    }

    private func playVisitVoice(_ url: URL) {
        let playback = viewModel.playbackURL(for: url)
        voicePlayer = AVPlayer(url: playback)
        voicePlayer?.play()
    }

    private func copyInviteCode() {
        UIPasteboard.general.string = viewModel.inviteCode
        viewModel.copyInviteCode()
    }

    private func tint(for tint: SocialPeerTint) -> Color {
        switch tint {
        case .accent:
            KelinColor.accent
        case .warm:
            KelinColor.accentWarm
        case .cold:
            KelinColor.accentCold
        }
    }
}

private struct VisitCardTap: ViewModifier {
    let enabled: Bool
    let action: () -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content
                .contentShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
                .onTapGesture(perform: action)
        } else {
            content
        }
    }
}

private struct OutboundReplyAccessibility: ViewModifier {
    let expands: Bool
    let expanded: Bool
    let action: () -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if expands {
            content.accessibilityAction(named: expanded ? String(localized: "收起") : String(localized: "展开"), action)
        } else {
            content
        }
    }
}

private struct FootprintVisitCardView: View {
    let card: FootprintVisitCard
    let pulse: Bool
    let reduceMotion: Bool
    var isExpanded = false
    var isLoadingReply = false
    let onReply: () -> Void
    let onOpen: () -> Void
    var onPlayVoice: (URL) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if !card.expandsReply, !card.quote.isEmpty {
                quoteBlock
            }
            if !card.expandsReply, card.voice != nil || card.token != nil {
                VStack(spacing: 8) {
                    if let voice = card.voice {
                        voiceRow(voice)
                    }
                    if let token = card.token {
                        tokenRow(token)
                    }
                }
            }
            if showsReply {
                replyContent
            }
            if card.replyTitle != nil || card.statusLine != nil || card.quietLine != nil || card.waitingLine != nil {
                accessory
            }
        }
        .padding(KelinSpacing.standard)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if card.showsUnread {
                Circle()
                    .fill(KelinColor.accent.opacity(0.16))
                    .frame(width: 112, height: 112)
                    .blur(radius: 18)
                    .offset(x: 36, y: -36)
                    .allowsHitTesting(false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        .modifier(VisitCardTap(enabled: acceptsCardTap, action: onOpen))
        .accessibilityElement(children: .contain)
        .modifier(OutboundReplyAccessibility(expands: card.expandsReply, expanded: isExpanded, action: onOpen))
    }

    private var acceptsCardTap: Bool {
        card.expandsReply || (card.lane != .inbound || card.statusLine == nil)
    }

    private var showsReply: Bool {
        guard card.expandsReply else {
            return card.echoCaption != nil && card.echoBody != nil
        }
        return isExpanded
    }

    private var replyContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let echoCaption = card.echoCaption, let echoBody = card.echoBody, !echoBody.isEmpty {
                echoBlock(caption: echoCaption, body: echoBody)
            } else if let echoCaption = card.echoCaption, card.replyVoice != nil || card.replyToken != nil {
                HStack(spacing: 4) {
                    Image(systemName: "arrowshape.turn.up.left")
                        .font(.system(size: 12, weight: .medium))
                    Text(echoCaption)
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(KelinColor.accent)
            }
            if card.replyVoice != nil || card.replyToken != nil {
                VStack(spacing: 8) {
                    if let voice = card.replyVoice {
                        voiceRow(voice)
                    }
                    if let token = card.replyToken {
                        tokenRow(token)
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            Image(systemName: card.symbolName)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(symbolColor)
                .frame(width: 28, height: 28)
                .background(KelinColor.surfaceSecondary)
                .clipShape(Circle())
                .accessibilityHidden(true)

            Text(card.title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)

            if let stage = card.stage {
                Text(stage)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Capsule())
            }

            Spacer(minLength: 8)

            if let badge = card.encounterBadge {
                Text(badge)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(KelinColor.surfaceSecondary)
                    .clipShape(Capsule())
            } else if let timeLabel = card.timeLabel {
                HStack(spacing: 6) {
                    if card.showsUnread {
                        Circle()
                            .fill(KelinColor.accent)
                            .frame(width: 6, height: 6)
                            .opacity(reduceMotion || !pulse ? 1 : 0.4)
                    }
                    Text(timeLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary.opacity(card.showsUnread ? 0.7 : 0.6))
                }
            }
        }
    }

    private var quoteBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let sentCaption = card.sentCaption {
                Text(sentCaption)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
            }
            Text(card.quote)
                .kelinTypography(
                    KelinTypography.body,
                    color: card.quoteEmphasized
                        ? KelinColor.textPrimary.opacity(0.95)
                        : KelinColor.textSecondary
                )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(KelinColor.surfaceSecondary.opacity(card.quoteEmphasized ? 0.6 : 0.4))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private func voiceRow(_ voice: FootprintVoiceMemo) -> some View {
        HStack(spacing: 10) {
            Button {
                if let playbackURL = voice.playbackURL {
                    onPlayVoice(playbackURL)
                }
            } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(KelinColor.backgroundBase)
                    .frame(width: 24, height: 24)
                    .background(KelinColor.accent)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(voice.caption)

            HStack(alignment: .center, spacing: 3) {
                ForEach(Array(waveHeights.enumerated()), id: \.offset) { _, height in
                    Capsule()
                        .fill(KelinColor.accent.opacity(0.75))
                        .frame(width: 2, height: height)
                }
            }
            .frame(height: 20)
            .accessibilityHidden(true)

            Text("\(voice.duration) \(voice.title)")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary)

            Spacer(minLength: 8)

            HStack(spacing: 3) {
                Image(systemName: "waveform")
                    .font(.system(size: 11, weight: .medium))
                Text(voice.caption)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(KelinColor.accentCold.opacity(0.9))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(KelinColor.surfaceSecondary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(voice.caption)，\(voice.duration) \(voice.title)")
    }

    private func tokenRow(_ token: FootprintToken) -> some View {
        HStack(spacing: 10) {
            ZStack {
                if let imageURL = token.imageURL {
                    AsyncImage(url: imageURL) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        KelinColor.surfaceSecondary
                    }
                } else {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    KelinColor.accentCold.opacity(0.55),
                                    KelinColor.accent.opacity(0.35),
                                    KelinColor.surfaceSecondary,
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: "diamond.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary.opacity(0.9))
                }
            }
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "diamond")
                        .font(.system(size: 11, weight: .medium))
                    Text(token.title)
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(KelinColor.accentWarm)
                Text(token.subtitle)
                    .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary.opacity(0.7))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(KelinColor.surfaceSecondary.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func echoBlock(caption: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "arrowshape.turn.up.left")
                    .font(.system(size: 12, weight: .medium))
                Text(caption)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(KelinColor.accent)
            Text(body)
                .kelinTypography(KelinTypography.body, color: KelinColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(KelinColor.accentSurface.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    @ViewBuilder
    private var accessory: some View {
        if let replyTitle = card.replyTitle {
            HStack(alignment: .center, spacing: 12) {
                if let replyHint = card.replyHint {
                    Text(replyHint)
                        .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary.opacity(0.6))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Button(action: onReply) {
                    HStack(spacing: 4) {
                        Text(replyTitle)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                    .padding(.horizontal, 16)
                    .frame(height: KelinSize.primaryButtonHeight)
                    .background(KelinColor.accent)
                    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(replyTitle)
            }
            .padding(.top, 2)
        } else if let statusLine = card.statusLine {
            HStack(spacing: 6) {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(KelinColor.success)
                Text(statusLine)
                    .kelinTypography(KelinTypography.secondary, color: KelinColor.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if card.expandsReply, isLoadingReply {
                    ProgressView()
                        .controlSize(.small)
                } else if card.expandsReply {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.5))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                } else if card.lane != .inbound {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.5))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(KelinColor.accentSurface.opacity(0.3))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                card.expandsReply
                    ? "\(statusLine)，\(isExpanded ? String(localized: "收起") : String(localized: "展开"))"
                    : statusLine
            )
        } else if let quietLine = card.quietLine {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .medium))
                Text(quietLine)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(KelinColor.textSecondary.opacity(0.5))
        } else if let waitingLine = card.waitingLine {
            HStack(spacing: 6) {
                Image(systemName: "hourglass")
                    .font(.system(size: 12, weight: .medium))
                Text(waitingLine)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
        }
    }

    private var symbolColor: Color {
        switch card.symbolTint {
        case .accent:
            KelinColor.accent
        case .warm:
            KelinColor.accentWarm
        case .cold:
            KelinColor.accentCold
        case .secondary:
            KelinColor.textSecondary
        }
    }

    private var waveHeights: [CGFloat] {
        [8, 16, 12, 20, 8, 14, 8]
    }
}

#Preview("无好友") {
    SocialView(
        viewModel: SocialViewModel(inviteCode: "ABCD2345", isOffline: false, visitEnabled: true),
        onBack: {}
    )
}

#Preview("未读明信片") {
    SocialView(
        viewModel: SocialViewModel(
            inviteCode: "ABCD2345",
            isOffline: false,
            visitEnabled: true,
            phase: .unreadPostcard
        ),
        onBack: {}
    )
}
