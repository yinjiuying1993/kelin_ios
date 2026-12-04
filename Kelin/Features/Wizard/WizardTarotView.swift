import SwiftUI

struct WizardTarotView: View {
    @Bindable var viewModel: WizardTarotViewModel
    let onBack: () -> Void
    let onStart: (WizardTarotRequest) -> Void
    let onOpenRecord: (UUID) -> Void

    @FocusState private var questionFocused: Bool

    private struct HistoryRecord: Identifiable {
        let id: String
        let cardName: String
        let orientation: String
        let question: String
        let dateText: String
        let spreadSummary: String
        let barColors: [Color]
        let badgeBackground: Color
        let badgeBorder: Color
        let nameColor: Color
        let orientationColor: Color
    }

    private func historyRecord(_ item: WizardReadingListItem, index: Int) -> HistoryRecord {
        let palettes: [(bar: [Color], badge: Color, border: Color, name: Color, orientation: Color)] = [
            (
                [KelinColor.accent, KelinColor.accentCold],
                KelinColor.accent.opacity(0.1),
                KelinColor.accent.opacity(0.2),
                KelinColor.primaryTint,
                KelinColor.accentCold.opacity(0.9)
            ),
            (
                [Color(wizardHex: 0xFBBF24), Color(wizardHex: 0xF97316)],
                Color(wizardHex: 0xFBBF24).opacity(0.1),
                Color(wizardHex: 0xFBBF24).opacity(0.2),
                Color(wizardHex: 0xFCD34D),
                KelinColor.accentWarm.opacity(0.9)
            ),
            (
                [KelinColor.accentCold, KelinColor.accent],
                KelinColor.accentCold.opacity(0.1),
                KelinColor.accentCold.opacity(0.25),
                KelinColor.accentCold,
                KelinColor.textSecondary
            )
        ]
        let palette = palettes[index % palettes.count]
        let badge = String(item.summary.prefix(2))
        return HistoryRecord(
            id: item.id.uuidString,
            cardName: badge.isEmpty ? String(localized: "牌") : badge,
            orientation: String(localized: "牌阵"),
            question: item.summary,
            dateText: WizardBirthChartRules.localMonthDayText(from: item.createdAt),
            spreadSummary: "",
            barColors: palette.bar,
            badgeBackground: palette.badge,
            badgeBorder: palette.border,
            nameColor: palette.name,
            orientationColor: palette.orientation
        )
    }

    private var trimmedQuestion: String {
        viewModel.questionText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var questionCodePointCount: Int {
        viewModel.questionCount
    }

    private var canStart: Bool {
        viewModel.canStart
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar

            ScrollView {
                VStack(spacing: 20) {
                    introCard
                    questionCard
                    startButton
                    historySection
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase)
        .kelinDismissKeyboardOnTap()
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .task {
            await viewModel.loadInitial()
        }
    }

    private var headerBar: some View {
        KelinPageHeader(
            title: String(localized: "塔罗"),
            onBack: onBack
        )
    }

    private var introCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 8) {
                    Text("✦")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(KelinColor.accent)
                        .frame(width: 20, height: 20)
                        .background(KelinColor.accent.opacity(0.2), in: Circle())

                    Text(String(localized: "三阵秘析 · 问一事"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.accentCold)
                        .tracking(1.2)
                }

                Spacer(minLength: 8)

                HStack(spacing: 4) {
                    Circle()
                        .fill(KelinColor.accentWarm)
                        .frame(width: 4, height: 4)
                    Text(String(localized: "大阿卡纳"))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(KelinColor.accentWarm)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(KelinColor.accentWarm.opacity(0.1), in: Capsule())
                .overlay {
                    Capsule().stroke(KelinColor.accentWarm.opacity(0.25), lineWidth: 1)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "三张牌 · 过去 · 现在 · 预示"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                    .tracking(0.3)

                Text(String(localized: "静心澄念，凝视心之所惑。牌阵以微言引机锋，映照万象之因果。"))
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background {
            ZStack {
                Color(wizardHex: 0x141824).opacity(0.9)
                Circle()
                    .fill(KelinColor.accent.opacity(0.15))
                    .frame(width: 144, height: 144)
                    .blur(radius: 32)
                    .offset(x: 100, y: -50)
                Circle()
                    .fill(KelinColor.accentWarm.opacity(0.1))
                    .frame(width: 112, height: 112)
                    .blur(radius: 28)
                    .offset(x: -90, y: 60)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.4), radius: 16, y: 6)
    }

    private var questionCard: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                if trimmedQuestion.isEmpty {
                    Text(String(localized: "想问的事写在这里，如：最近事业抉择、或感情发展..."))
                        .font(.system(size: 15))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.5))
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $viewModel.questionText)
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 96)
                    .focused($questionFocused)
                    .onChange(of: viewModel.questionText) { _, newValue in
                        if newValue.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.count > 200 {
                            viewModel.questionText = truncateToCodePoints(newValue, limit: 200)
                        }
                    }
            }

            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(KelinColor.accentCold)
                        .frame(width: 5, height: 5)
                    Text(String(localized: "意念澄澈·如实观照"))
                        .font(.system(size: 12))
                        .foregroundStyle(KelinColor.textSecondary)
                }

                Spacer(minLength: 8)

                Text("\(questionCodePointCount)/200")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(
                        viewModel.questionText.unicodeScalars.count > 200 ? KelinColor.danger : KelinColor.textSecondary
                    )
            }
            .padding(.top, 10)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Color.white.opacity(0.04))
                    .frame(height: 1)
            }
        }
        .padding(16)
        .background(Color(wizardHex: 0x141824).opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    questionFocused ? KelinColor.accent.opacity(0.5) : Color.white.opacity(0.08),
                    lineWidth: questionFocused ? 1.5 : 1
                )
        }
        .shadow(color: Color.black.opacity(0.35), radius: 12, y: 4)
    }

    private var startButton: some View {
        Button {
            guard let request = viewModel.prepareSubmission() else { return }
            onStart(request)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(wizardHex: 0xFDE68A))

                Text(String(localized: "开始抽牌 · 感应牌阵"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .tracking(0.5)

                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background {
                LinearGradient(
                    colors: [
                        Color(wizardHex: 0x8C7CFF),
                        Color(wizardHex: 0x7B66FF),
                        Color(wizardHex: 0xD59850)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: Color(wizardHex: 0x8C7CFF).opacity(0.38), radius: 14, y: 4)
        }
        .buttonStyle(WizardFormPressStyle())
        .disabled(!canStart)
        .opacity(canStart ? 1 : 0.45)
    }

    private var historySection: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(KelinColor.accentWarm)
                        .frame(width: 28, height: 28)
                        .background(KelinColor.surfaceSecondary.opacity(0.8), in: RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.05), lineWidth: 1)
                        }

                    Text(String(localized: "历史档案"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .tracking(0.3)
                }

                Spacer(minLength: 8)

                HStack(spacing: 4) {
                    Circle()
                        .fill(KelinColor.accentWarm.opacity(0.7))
                        .frame(width: 5, height: 5)
                    Text(String(format: String(localized: "共 %lld 卷"), Int64(viewModel.items.count)))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.04), in: Capsule())
                .overlay {
                    Capsule().stroke(Color.white.opacity(0.05), lineWidth: 1)
                }
            }
            .padding(.horizontal, 4)

            VStack(spacing: 10) {
                if viewModel.items.isEmpty {
                    WizardEmptyArchive()
                } else {
                    ForEach(Array(viewModel.items.enumerated()), id: \.element.id) { index, item in
                        Button {
                            onOpenRecord(item.id)
                        } label: {
                            historyCard(historyRecord(item, index: index))
                        }
                        .buttonStyle(.plain)
                        .onAppear {
                            if item.id == viewModel.items.last?.id {
                                Task { await viewModel.loadMore() }
                            }
                        }
                    }
                }
            }
        }
        .padding(.top, 4)
    }

    private func historyCard(_ item: HistoryRecord) -> some View {
        HStack(spacing: 12) {
            VStack(spacing: 2) {
                Text(item.cardName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(item.nameColor)
                    .lineLimit(1)
                Text(item.orientation)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(item.orientationColor)
            }
            .frame(width: 48, height: 48)
            .background(item.badgeBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(item.badgeBorder, lineWidth: 1)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.question)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary.opacity(0.9))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(item.dateText)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(KelinColor.accentCold.opacity(0.8))
                    Text("·")
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.3))
                    Text(item.spreadSummary)
                        .font(.system(size: 11))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.45))
        }
        .padding(14)
        .background(Color(wizardHex: 0x141824).opacity(0.85))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: item.barColors, startPoint: .top, endPoint: .bottom))
                .frame(width: 4)
                .padding(.vertical, 8)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.3), radius: 8, y: 2)
    }

    private func truncateToCodePoints(_ text: String, limit: Int) -> String {
        var count = 0
        var result = ""
        for scalar in text.unicodeScalars {
            if count >= limit { break }
            result.unicodeScalars.append(scalar)
            count += 1
        }
        return result
    }
}

struct WizardTarotResultView: View {
    @Bindable var viewModel: WizardTarotViewModel
    let readingID: UUID
    let onBack: () -> Void

    @State private var detail: WizardTarotReading?
    @State private var loadError: AppError?

    private var readings: [TarotReadingBlock] {
        guard let detail else { return [] }
        let cards = Array(WizardTarotRules.orderedCards(detail.cards).prefix(3))
        guard cards.count == 3 else { return [] }
        let bodies = [detail.past, detail.present, detail.future]
        let positions = [
            String(localized: "过去"),
            String(localized: "现在"),
            String(localized: "未来")
        ]
        let tones = [KelinColor.accentCold, KelinColor.accent, KelinColor.accentWarm]
        let fills = [KelinColor.surfaceSecondary, KelinColor.accentSurface, KelinColor.surfaceSecondary]
        let icons = ["sparkle", "drop.fill", "sun.max.fill"]
        return zip(cards.indices, cards).map { index, card in
            let facing = card.isReversed ? String(localized: "逆位") : String(localized: "正位")
            return TarotReadingBlock(
                position: positions[index],
                tone: tones[index],
                pillFill: fills[index],
                name: "\(card.name) · \(facing)",
                hint: facing,
                body: WizardBirthChartRules.displaySectionText(bodies[index]).text,
                insight: facing,
                insightIcon: icons[index]
            )
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 16) {
                    spreadCard
                    questionCard
                    ForEach(readings) { reading in
                        readingCard(reading)
                    }
                    footerNote
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KelinColor.backgroundBase.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .preferredColorScheme(.dark)
        .navigationBarBackButtonHidden(true)
        .task(id: readingID) {
            await load()
        }
    }

    private func load() async {
        if let cached = viewModel.cachedReading(id: readingID) {
            detail = cached
            return
        }
        do {
            detail = try await viewModel.loadDetail(id: readingID)
            loadError = nil
        } catch let error as AppError {
            loadError = error
        } catch {
            loadError = .unknown(requestID: "")
        }
    }

    private var header: some View {
        KelinPageHeader(
            title: String(localized: "塔罗"),
            onBack: onBack
        )
    }

    private var spreadCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 6) {
                Circle()
                    .fill(KelinColor.accent)
                    .frame(width: 6, height: 6)
                Text(String(localized: "三牌时空阵 · 归元印证"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .tracking(0.4)
            }
            .padding(.bottom, 4)

            VStack(spacing: 0) {
                ForEach(Array(readings.enumerated()), id: \.element.id) { index, reading in
                    spreadRow(reading)
                    if index < readings.count - 1 {
                        Rectangle()
                            .fill(KelinColor.surfaceSecondary.opacity(0.6))
                            .frame(height: 1)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 2, y: 1)
    }

    private func spreadRow(_ reading: TarotReadingBlock) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 12) {
                Text(reading.position)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(reading.tone)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(reading.pillFill, in: Capsule())
                Text(reading.name)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(KelinColor.textPrimary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(reading.hint)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary)
                .lineLimit(1)
        }
        .padding(.vertical, 10)
    }

    private var questionCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(localized: "所问之事"))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary)
            Text(detail?.question ?? "")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 2, y: 1)
    }

    private func readingCard(_ reading: TarotReadingBlock) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(reading.tone)
                        .frame(width: 6, height: 6)
                    Text(reading.position)
                        .font(.system(size: 12, weight: .medium))
                        .tracking(0.4)
                }
                .foregroundStyle(reading.tone)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(reading.pillFill, in: Capsule())

                Text(reading.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text(reading.hint)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .lineLimit(1)
            }

            Rectangle()
                .fill(KelinColor.surfaceSecondary.opacity(0.6))
                .frame(height: 1)

            Text(reading.body)
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textPrimary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: reading.insightIcon)
                    .font(.system(size: 16))
                    .foregroundStyle(reading.tone)
                    .padding(.top, 2)
                Text(reading.insight)
                    .font(.system(size: 13))
                    .foregroundStyle(KelinColor.textSecondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfaceSecondary.opacity(0.4), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 2, y: 1)
    }

    private var footerNote: some View {
        VStack(spacing: 6) {
            Capsule()
                .fill(Color(wizardHex: 0x474554).opacity(0.4))
                .frame(width: 24, height: 1)
            Text(String(localized: "卦随心转 · 象自意生"))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.7))
                .tracking(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

private struct TarotReadingBlock: Identifiable {
    let position: String
    let tone: Color
    let pillFill: Color
    let name: String
    let hint: String
    let body: String
    let insight: String
    let insightIcon: String
    var id: String { position }
}

#Preview("塔罗") {
    WizardTarotView(
        viewModel: WizardTarotViewModel(service: MockWizardService()),
        onBack: {},
        onStart: { _ in },
        onOpenRecord: { _ in }
    )
}

#Preview("塔罗结果") {
    WizardTarotResultView(
        viewModel: WizardTarotViewModel(service: MockWizardService()),
        readingID: UUID(),
        onBack: {}
    )
}