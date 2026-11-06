import SwiftUI

struct AskQuestionDetailView: View {
    let content: AskQuestionDetailContent
    let onBack: () -> Void
    let onReview: () -> Void
    let onOpenSpirit: (String) -> Void

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [
                    KelinColor.accent.opacity(0.08),
                    KelinColor.surfacePrimary.opacity(0.4),
                    Color.clear,
                ],
                center: UnitPoint(x: 0.5, y: 0.18),
                startRadius: 0,
                endRadius: 420
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(spacing: 12) {
                        sceneBadge
                        ForEach(Array(content.turns.enumerated()), id: \.offset) { _, turn in
                            switch turn {
                            case let .user(user):
                                userBubble(user)
                            case let .spirit(spirit):
                                spiritCard(spirit)
                            }
                        }
                        if let locked = content.reviewLocked {
                            reviewLockedCard(locked)
                        } else if content.isReviewPending {
                            pendingReviewCard
                        }
                        footnote
                        homeIndicator
                    }
                    .padding(.horizontal, KelinSpacing.pageHorizontal)
                    .padding(.top, KelinSpacing.section)
                    .padding(.bottom, KelinSpacing.section)
                }
                .scrollIndicators(.hidden)
            }
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var header: some View {
        ZStack {
            Text(String(localized: "问艺解答"))
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
        .background(KelinColor.backgroundBase.opacity(0.92))
        .shadow(color: .black.opacity(0.25), radius: 4, y: 1)
    }

    private var sceneBadge: some View {
        Text(content.sceneBadge)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(KelinColor.textSecondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .background(KelinColor.surfaceSecondary.opacity(0.7))
            .clipShape(Capsule())
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
    }

    private func userBubble(_ turn: AskDetailUserTurn) -> some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 6) {
                Text(String(localized: "我"))
                Circle()
                    .fill(KelinColor.textSecondary.opacity(0.4))
                    .frame(width: 4, height: 4)
                Text(turn.phase == .initial ? String(localized: "初问") : String(localized: "追问"))
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(KelinColor.textSecondary)
            .padding(.trailing, 4)

            Text(turn.text)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .multilineTextAlignment(.leading)
                .padding(KelinSpacing.standard)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 48)
                .background(KelinColor.accentSurface)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: KelinRadius.standard,
                        bottomLeadingRadius: KelinRadius.standard,
                        bottomTrailingRadius: KelinRadius.standard,
                        topTrailingRadius: 4
                    )
                )
                .shadow(color: .black.opacity(0.2), radius: 6, y: 2)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func spiritCard(_ turn: AskDetailSpiritTurn) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        KelinColor.accent.opacity(0.4),
                                        KelinColor.accentCold.opacity(0.4),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 24, height: 24)
                            .blur(radius: 4)
                        Circle()
                            .fill(KelinColor.surfaceSecondary)
                            .frame(width: 40, height: 40)
                            .overlay {
                                Image(systemName: turn.skillSymbol)
                                    .font(.system(size: 18))
                                    .foregroundStyle(KelinColor.accent)
                            }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            if let spiritID = turn.spiritPublicID {
                                Button {
                                    onOpenSpirit(spiritID.uuidString.lowercased())
                                } label: {
                                    Text(turn.answererName)
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(KelinColor.accent)
                                        .underline(color: KelinColor.accent.opacity(0.35))
                                }
                                .buttonStyle(.plain)
                            } else {
                                Text(turn.answererName)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(KelinColor.textPrimary)
                            }
                            Text(
                                turn.replyKind == .firstAnswer
                                    ? String(localized: "解答")
                                    : String(localized: "续答")
                            )
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(
                                turn.replyKind == .continuation
                                    ? KelinColor.accent
                                    : KelinColor.textSecondary
                            )
                        }
                        spiritSubtitle(turn)
                    }
                }
                Spacer(minLength: 8)
                Text(turn.trailingTime)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(turn.paragraphs, id: \.self) { paragraph in
                    Text(paragraph)
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.large, style: .continuous))
        .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
    }

    @ViewBuilder
    private func spiritSubtitle(_ turn: AskDetailSpiritTurn) -> some View {
        if turn.replyKind == .firstAnswer, let skill = turn.skillTitle {
            HStack(spacing: 8) {
                Text("《\(skill)》")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(KelinColor.accent)
                Circle()
                    .fill(KelinColor.textSecondary.opacity(0.4))
                    .frame(width: 4, height: 4)
                if let rank = turn.rankTitle {
                    Text(rank)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(KelinColor.accentSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
        } else if let subtitle = turn.skillSubtitle {
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textSecondary)
        }
    }

    private func reviewLockedCard(_ locked: AskDetailReviewLocked) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [KelinColor.accentSurface.opacity(0.2), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .allowsHitTesting(false)

                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top) {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(KelinColor.accentSurface)
                                .frame(width: 28, height: 28)
                                .overlay {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(KelinColor.success)
                                }
                            HStack(spacing: 8) {
                                Text(String(localized: "评价已记下"))
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(KelinColor.textPrimary)
                                Text(locked.ratingTitle)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(KelinColor.success)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(KelinColor.accentSurface)
                                    .clipShape(Capsule())
                            }
                        }
                        Spacer(minLength: 8)
                        Text(locked.experienceNote)
                            .font(.system(size: 13))
                            .foregroundStyle(KelinColor.textSecondary)
                    }

                    Text(locked.imprintNote)
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.8))
                        .padding(.leading, 36)

                    if let letter = locked.letter {
                        Rectangle()
                            .fill(KelinColor.textSecondary.opacity(0.15))
                            .frame(height: 1)

                        HStack(spacing: 6) {
                            Image(systemName: "envelope.open.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(KelinColor.accent)
                            Text(letter.title)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(KelinColor.textSecondary)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(letter.body)
                                .font(.system(size: 13))
                                .foregroundStyle(KelinColor.textPrimary.opacity(0.9))
                                .italic()
                                .fixedSize(horizontal: false, vertical: true)
                            HStack {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(KelinColor.accent)
                                        .frame(width: 6, height: 6)
                                    Text(letter.readNote)
                                }
                                Spacer(minLength: 8)
                                Text(letter.sealNote)
                            }
                            .font(.system(size: 12))
                            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(KelinColor.surfaceSecondary.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous)
                                .stroke(KelinColor.textSecondary.opacity(0.1), lineWidth: 1)
                        }
                    }
                }
                .padding(KelinSpacing.standard)
            }
        }
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.large, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: KelinRadius.large, style: .continuous)
                .stroke(KelinColor.textSecondary.opacity(0.1), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
        .padding(.top, 4)
    }

    private var pendingReviewCard: some View {
        Button(action: onReview) {
            HStack(spacing: 12) {
                Circle()
                    .fill(KelinColor.accentSurface)
                    .frame(width: 32, height: 32)
                    .overlay {
                        Image(systemName: "text.bubble")
                            .font(.system(size: 16))
                            .foregroundStyle(KelinColor.accent)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "尚未评价本次解答"))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                    Text(String(localized: "去评定心境得分，提交后归档至全部问答"))
                        .font(.system(size: 11))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 16))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            .padding(14)
            .background(KelinColor.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous)
                    .stroke(KelinColor.accent.opacity(0.3), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var footnote: some View {
        Text(content.footnote)
            .font(.system(size: 13))
            .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
            .padding(.horizontal, 4)
    }

    private var homeIndicator: some View {
        Capsule()
            .fill(KelinColor.textSecondary.opacity(0.2))
            .frame(width: 134, height: 5)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
    }
}

#Preview("问艺解答") {
    AskQuestionDetailView(
        content: .forRecord(id: "rain")!,
        onBack: {},
        onReview: {},
        onOpenSpirit: { _ in }
    )
}
