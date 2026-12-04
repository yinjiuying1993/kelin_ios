import SwiftUI

struct WizardDivinationView: View {
    @Bindable var viewModel: WizardDivinationViewModel
    let onBack: () -> Void
    let onStart: (WizardDivinationRequest) -> Void
    let onOpenRecord: (UUID) -> Void

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case upper
        case lower
        case question
    }

    private var trimmedQuestion: String {
        viewModel.questionText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var questionCodePointCount: Int {
        trimmedQuestion.unicodeScalars.count
    }

    private var canStart: Bool {
        viewModel.canStart
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar

            ScrollView {
                VStack(spacing: 24) {
                    formCard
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
            title: String(localized: "求签"),
            onBack: onBack
        )
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            numbersSection
            questionSection
            startButton
        }
        .padding(20)
        .background {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(wizardHex: 0x161A28),
                        Color(wizardHex: 0x141724),
                        Color(wizardHex: 0x12141F)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Circle()
                    .fill(KelinColor.accent.opacity(0.1))
                    .frame(width: 144, height: 144)
                    .blur(radius: 32)
                    .offset(x: 120, y: -60)
                Circle()
                    .fill(Color(wizardHex: 0xE59866).opacity(0.1))
                    .frame(width: 144, height: 144)
                    .blur(radius: 32)
                    .offset(x: -120, y: 80)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.45), radius: 16, y: 6)
    }

    private var numbersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color(wizardHex: 0xE59866))
                    Text(String(localized: "感应灵数（1 - 999）"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary.opacity(0.8))
                        .tracking(0.5)
                }

                Spacer(minLength: 8)

                Button(action: randomizeNumbers) {
                    HStack(spacing: 6) {
                        Image(systemName: "dice.fill")
                            .font(.system(size: 12, weight: .semibold))
                        Text(String(localized: "随缘定数"))
                            .font(.system(size: 12, weight: .medium))
                            .tracking(0.5)
                    }
                    .foregroundStyle(KelinColor.primaryTint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(KelinColor.accent.opacity(0.15), in: Capsule())
                    .overlay {
                        Capsule().stroke(KelinColor.accent.opacity(0.3), lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 14) {
                numberField(
                    label: String(localized: "上卦"),
                    text: $viewModel.firstText,
                    field: .upper
                )
                numberField(
                    label: String(localized: "下卦"),
                    text: $viewModel.secondText,
                    field: .lower
                )
            }
        }
    }

    private func numberField(label: String, text: Binding<String>, field: Field) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(KelinColor.backgroundBase.opacity(0.9))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(
                            focusedField == field ? KelinColor.accent.opacity(0.7) : Color.white.opacity(0.08),
                            lineWidth: focusedField == field ? 1.5 : 1
                        )
                }

            VStack(spacing: 0) {
                HStack {
                    Text(label)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(
                            focusedField == field ? KelinColor.accent.opacity(0.7) : KelinColor.textSecondary.opacity(0.5)
                        )
                        .padding(.leading, 12)
                        .padding(.top, 8)
                    Spacer(minLength: 0)
                }

                TextField("", text: text)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(focusedField == field ? KelinColor.primaryTint : KelinColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .keyboardType(.numberPad)
                    .focused($focusedField, equals: field)
                    .onChange(of: text.wrappedValue) { _, newValue in
                        text.wrappedValue = clampedNumberText(newValue)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 8)
            }
        }
        .frame(height: 56)
    }

    private var questionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "questionmark.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(KelinColor.accent)
                    Text(String(localized: "所占何事"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary.opacity(0.8))
                        .tracking(0.5)
                }

                Spacer(minLength: 8)

                Text(String(localized: "心诚则灵 · 一问一卜"))
                    .font(.system(size: 11))
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.65))
            }

            VStack(spacing: 0) {
                TextEditor(text: $viewModel.questionText)
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 72)
                    .focused($focusedField, equals: .question)
                    .onChange(of: viewModel.questionText) { _, newValue in
                        if newValue.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.count > 200 {
                            viewModel.questionText = truncateToCodePoints(newValue, limit: 200)
                        }
                    }

                HStack {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(KelinColor.success)
                            .frame(width: 4, height: 4)
                        Text(String(localized: "专注意念即可感应"))
                            .font(.system(size: 11))
                            .foregroundStyle(KelinColor.textSecondary.opacity(0.55))
                    }

                    Spacer(minLength: 8)

                    Text("\(questionCodePointCount)/200")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.65))
                        .monospacedDigit()
                }
                .padding(.top, 8)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Color.white.opacity(0.04))
                        .frame(height: 1)
                }
            }
            .padding(14)
            .background(KelinColor.backgroundBase.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(
                        focusedField == .question ? KelinColor.accent.opacity(0.7) : Color.white.opacity(0.08),
                        lineWidth: focusedField == .question ? 1.5 : 1
                    )
            }
        }
    }

    private var startButton: some View {
        Button {
            guard let request = viewModel.prepareSubmission() else {
                return
            }
            onStart(request)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(wizardHex: 0xFDE68A))

                Text(String(localized: "开始解卦 · 灵数定爻"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .tracking(0.5)

                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background {
                LinearGradient(
                    colors: [
                        Color(wizardHex: 0x7465E8),
                        Color(wizardHex: 0xA379F7),
                        Color(wizardHex: 0xD48B80),
                        Color(wizardHex: 0xF2A07B)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
            .shadow(color: KelinColor.accent.opacity(0.35), radius: 12, y: 4)
        }
        .buttonStyle(WizardFormPressStyle())
        .disabled(!canStart)
        .opacity(canStart ? 1 : 0.45)
    }

    private var historySection: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "clock")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(KelinColor.primaryTint)
                        .frame(width: 22, height: 22)
                        .background(KelinColor.accent.opacity(0.15), in: Circle())
                        .overlay {
                            Circle().stroke(KelinColor.accent.opacity(0.3), lineWidth: 1)
                        }

                    Text(String(localized: "历史档案"))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .tracking(0.5)
                }

                Spacer(minLength: 8)

                HStack(spacing: 4) {
                    Circle()
                        .fill(KelinColor.success)
                        .frame(width: 5, height: 5)
                    Text(String(format: String(localized: "共 %lld 条记录"), viewModel.items.count))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.04), in: Capsule())
                .overlay {
                    Capsule().stroke(Color.white.opacity(0.06), lineWidth: 1)
                }
            }
            .padding(.horizontal, 4)

            VStack(spacing: 12) {
                if viewModel.items.isEmpty {
                    WizardEmptyArchive()
                } else {
                    ForEach(Array(viewModel.items.enumerated()), id: \.element.id) { index, item in
                        Button {
                            onOpenRecord(item.id)
                        } label: {
                            historyCard(item, index: index)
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
    }

    private func historyCard(_ item: WizardReadingListItem, index: Int) -> some View {
        let palette = historyPalette(index)
        return HStack(spacing: 14) {
                VStack(spacing: 2) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.omen)
                    Text(String(localized: "签"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(palette.omen)
                }
                .frame(width: 44, height: 44)
                .background(palette.badgeBackground)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(palette.badgeBorder, lineWidth: 1)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.summary)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .lineLimit(1)

                    Text(WizardBirthChartRules.localMonthDayText(from: item.createdAt))
                        .font(.system(size: 12))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.65))
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.55))
                .frame(width: 32, height: 32)
                .background(Color.white.opacity(0.03), in: Circle())
        }
        .padding(16)
        .background {
            LinearGradient(
                colors: [Color(wizardHex: 0x171B2A), Color(wizardHex: 0x141824)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: palette.barColors, startPoint: .top, endPoint: .bottom))
                .frame(width: 4)
                .padding(.vertical, 8)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.3), radius: 8, y: 2)
    }

    private func historyPalette(_ index: Int) -> (omen: Color, barColors: [Color], badgeBackground: Color, badgeBorder: Color) {
        switch index % 3 {
        case 0:
            return (
                KelinColor.accent,
                [KelinColor.accent, KelinColor.success],
                KelinColor.accentSurface,
                KelinColor.accent.opacity(0.3)
            )
        case 1:
            return (
                Color(wizardHex: 0xFFBA49),
                [KelinColor.accent, Color(wizardHex: 0xE59866)],
                Color(wizardHex: 0x231F3D),
                KelinColor.accent.opacity(0.3)
            )
        default:
            return (
                KelinColor.accentWarm,
                [Color(wizardHex: 0xE59866), KelinColor.danger],
                Color(wizardHex: 0x2D231E),
                KelinColor.accentWarm.opacity(0.3)
            )
        }
    }

    private func randomizeNumbers() {
        viewModel.firstText = String(Int.random(in: 1 ... 999))
        viewModel.secondText = String(Int.random(in: 1 ... 999))
    }

    private func clampedNumberText(_ raw: String) -> String {
        let digits = raw.filter { $0.isNumber }
        guard !digits.isEmpty else { return "" }
        guard let value = Int(digits) else { return digits }
        if value > 999 { return "999" }
        return String(value)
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

struct WizardDivinationResultView: View {
    @Bindable var viewModel: WizardDivinationViewModel
    let readingID: UUID
    let onBack: () -> Void

    @State private var reading: WizardDivinationReading?
    @State private var loadError: AppError?

    var body: some View {
        VStack(spacing: 0) {
            header
            if let reading {
                ScrollView {
                    resultCard(reading)
                        .padding(.horizontal, KelinSpacing.pageHorizontal)
                        .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            } else if loadError != nil {
                Text(String(localized: "没有找到"))
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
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

    private var header: some View {
        KelinPageHeader(
            title: String(localized: "求签"),
            onBack: onBack
        )
    }

    private func resultCard(_ reading: WizardDivinationReading) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            hexagramSection(reading)
            verseCard(reading.verse)
            questionCard(reading.question)
            readingSection(reading)
            footerNote
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(KelinColor.surfacePrimary)
                Circle()
                    .fill(KelinColor.accent.opacity(0.1))
                    .frame(width: 192, height: 192)
                    .blur(radius: 48)
                    .offset(y: -96)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.28), radius: 18, y: 10)
    }

    private func hexagramSection(_ reading: WizardDivinationReading) -> some View {
        let lines = Self.hexagramLines(upper: reading.upper, lower: reading.lower, movingLine: reading.movingLine)
        return VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                Text("✦ \(reading.grade) ✦")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(2)
            }
            .foregroundStyle(KelinColor.accentWarm)
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .background(KelinColor.accentSurface, in: Capsule())
            .overlay {
                Capsule().stroke(KelinColor.accentWarm.opacity(0.3), lineWidth: 1)
            }

            HStack(alignment: .center, spacing: 12) {
                hexagramColumn(
                    lines: lines.primary,
                    title: reading.primaryName,
                    titleColor: KelinColor.textPrimary
                )
                VStack(spacing: 4) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(KelinColor.accentWarm)
                        .frame(width: 36, height: 36)
                        .background(KelinColor.surfaceSecondary.opacity(0.9), in: Circle())
                        .overlay {
                            Circle().stroke(KelinColor.accentWarm.opacity(0.4), lineWidth: 1)
                        }
                    Text(WizardDivinationRules.movingLineTitle(reading.movingLine))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(KelinColor.accentWarm)
                        .tracking(0.6)
                }
                hexagramColumn(
                    lines: lines.changed,
                    title: reading.changedName,
                    titleColor: KelinColor.textSecondary
                )
            }
            .padding(.top, 8)
        }
        .padding(.top, 4)
        .frame(maxWidth: .infinity)
    }

    private func verseCard(_ verse: String) -> some View {
        let display = WizardDivinationRules.verseDisplay(verse)
        let lines = display.text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "sparkle")
                    .font(.system(size: 14))
                Text(String(localized: "【 签语 · 灵鉴 】"))
                    .font(.system(size: 12, weight: .medium))
                    .tracking(2)
                Image(systemName: "sparkle")
                    .font(.system(size: 14))
            }
            .foregroundStyle(KelinColor.accentWarm)

            VStack(spacing: 4) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                }
            }
            .font(.system(size: 14))
            .foregroundStyle(display.isPlaceholder ? KelinColor.textSecondary : KelinColor.textPrimary)
            .tracking(display.isPlaceholder ? 0 : 2)
            .lineSpacing(4)
            .multilineTextAlignment(.center)
            .padding(.vertical, 4)

            Capsule()
                .fill(KelinColor.accent.opacity(0.2))
                .frame(width: 48, height: 1)
                .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color(wizardHex: 0x14121A).opacity(0.9), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(KelinColor.accent.opacity(0.2), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.2), radius: 6, y: 2)
    }

    private func questionCard(_ question: String) -> some View {
        let display = WizardBirthChartRules.displaySectionText(question)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 14))
                    .foregroundStyle(KelinColor.accent)
                Text(String(localized: "所问之意"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(KelinColor.textSecondary)
                    .tracking(0.4)
            }
            Text(display.isPlaceholder ? display.text : "「\(display.text)」")
                .font(.system(size: 15))
                .foregroundStyle(display.isPlaceholder ? KelinColor.textSecondary : KelinColor.textPrimary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfaceSecondary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func readingSection(_ reading: WizardDivinationReading) -> some View {
        let answer = WizardBirthChartRules.displaySectionText(reading.answer)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Capsule()
                    .fill(KelinColor.accent)
                    .frame(width: 4, height: 14)
                Text(String(localized: "解答"))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(KelinColor.textPrimary)
                    .tracking(0.4)
            }
            Text("\(reading.primaryName) · \(WizardDivinationRules.movingLineTitle(reading.movingLine))")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KelinColor.accentCold)
                .tracking(0.4)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(wizardHex: 0x14121A).opacity(0.8), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Text(answer.text)
                .font(.system(size: 15))
                .foregroundStyle(answer.isPlaceholder ? KelinColor.textSecondary : KelinColor.textPrimary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func load() async {
        if let cached = viewModel.cachedReading(id: readingID) {
            reading = cached
            return
        }
        do {
            reading = try await viewModel.loadDetail(id: readingID)
            loadError = nil
        } catch let error as AppError {
            loadError = error
        } catch {
            loadError = .unknown(requestID: "")
        }
    }

    private static func hexagramLines(
        upper: Int,
        lower: Int,
        movingLine: Int
    ) -> (primary: [DivinationResultYao], changed: [DivinationResultYao]) {
        var bits = trigramBits(lower) + trigramBits(upper)
        if bits.count < 6 {
            bits = Array(repeating: false, count: 6)
        }
        let movingIndex = (1 ... 6).contains(movingLine) ? movingLine - 1 : nil
        let primary = displayLines(bits, movingIndex: movingIndex)
        var changedBits = bits
        if let movingIndex {
            changedBits[movingIndex].toggle()
        }
        return (primary, displayLines(changedBits, movingIndex: movingIndex))
    }

    private static func displayLines(_ bottomToTop: [Bool], movingIndex: Int?) -> [DivinationResultYao] {
        bottomToTop.reversed().enumerated().map { offset, yang in
            let sourceIndex = bottomToTop.count - 1 - offset
            let highlighted = sourceIndex == movingIndex
            let color: Color = highlighted ? KelinColor.accentWarm : KelinColor.accentCold.opacity(0.7)
            return yang ? .solid(color) : .broken(color)
        }
    }

    private static func trigramBits(_ value: Int) -> [Bool] {
        switch value {
        case 1: [true, true, true]
        case 2: [true, true, false]
        case 3: [true, false, true]
        case 4: [false, false, true]
        case 5: [true, false, false]
        case 6: [false, true, false]
        case 7: [false, true, true]
        default: [false, false, false]
        }
    }

    private func hexagramColumn(lines: [DivinationResultYao], title: String, titleColor: Color) -> some View {
        VStack(spacing: 8) {
            VStack(spacing: 3) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    DivinationResultYaoMark(yao: line)
                }
            }
            .frame(width: 96, height: 96)
            .background(KelinColor.surfaceSecondary, in: Circle())
            .overlay {
                Circle().stroke(KelinColor.accent.opacity(0.2), lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.28), radius: 8, y: 4)

            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(titleColor)
                .tracking(2)
        }
    }

    private var footerNote: some View {
        Text(String(localized: "事从虚中见 · 意向静里求"))
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(KelinColor.textSecondary.opacity(0.4))
            .tracking(2)
            .frame(maxWidth: .infinity)
            .padding(.top, 12)
            .padding(.bottom, 4)
    }
}

private enum DivinationResultYao {
    case solid(Color)
    case broken(Color)
}

private struct DivinationResultYaoMark: View {
    let yao: DivinationResultYao

    var body: some View {
        switch yao {
        case .solid(let color):
            Capsule()
                .fill(color)
                .frame(width: 36, height: 2.5)
        case .broken(let color):
            HStack(spacing: 4) {
                Capsule().fill(color).frame(width: 16, height: 2.5)
                Capsule().fill(color).frame(width: 16, height: 2.5)
            }
        }
    }
}

#Preview("求签") {
    WizardDivinationView(
        viewModel: WizardDivinationViewModel(service: MockWizardService()),
        onBack: {},
        onStart: { _ in },
        onOpenRecord: { _ in }
    )
}

#Preview("求签结果") {
    WizardDivinationResultView(
        viewModel: WizardDivinationViewModel(service: MockWizardService()),
        readingID: UUID(),
        onBack: {}
    )
}