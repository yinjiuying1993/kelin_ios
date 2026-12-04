import SwiftUI

struct WizardBirthChartFormView: View {
    @Bindable var viewModel: WizardPeachViewModel
    let variant: WizardBirthChartVariant
    let onBack: () -> Void
    let onStart: (WizardBirthChartRequest) -> Void
    let onOpenRecord: (UUID) -> Void

    @State private var calendarType: WizardChartCalendarType = .solar
    @State private var isLeapMonth: Bool = false
    @State private var yearText: String = ""
    @State private var monthText: String = ""
    @State private var dayText: String = ""
    @State private var selectedShichen: WizardShichen = WizardShichen.all[6]
    @State private var gender: WizardChartGender
    @State private var isShowingShichenPicker: Bool = false

    init(
        viewModel: WizardPeachViewModel,
        variant: WizardBirthChartVariant,
        onBack: @escaping () -> Void,
        onStart: @escaping (WizardBirthChartRequest) -> Void,
        onOpenRecord: @escaping (UUID) -> Void
    ) {
        self.viewModel = viewModel
        self.variant = variant
        self.onBack = onBack
        self.onStart = onStart
        self.onOpenRecord = onOpenRecord
        _gender = State(initialValue: variant == .peach ? .female : .male)
    }

    private var screenTitle: String {
        switch variant {
        case .peach:
            String(localized: "桃花")
        case .ziwei:
            String(localized: "紫微")
        }
    }

    private var startButtonTitle: String {
        switch variant {
        case .peach:
            String(localized: "启盘排演 · 测算正缘")
        case .ziwei:
            String(localized: "启盘排演 · 推演紫微")
        }
    }

    private var startButtonGradient: [Color] {
        switch variant {
        case .peach:
            [Color(wizardHex: 0x8C7CFF), Color(wizardHex: 0x7B66FF), Color(wizardHex: 0xD59850)]
        case .ziwei:
            [Color(wizardHex: 0xE77A38), Color(wizardHex: 0xA855F7), Color(wizardHex: 0x7C3AED)]
        }
    }

    private var startButtonShadow: Color {
        switch variant {
        case .peach:
            Color(wizardHex: 0x8C7CFF).opacity(0.38)
        case .ziwei:
            Color(wizardHex: 0xA855F7).opacity(0.4)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar

            ScrollView {
                VStack(spacing: 20) {
                    formCard
                    startButton
                    historySection
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, 12)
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
        .sheet(isPresented: $isShowingShichenPicker) {
            WizardShichenPickerSheet(
                selected: $selectedShichen,
                onDismiss: { isShowingShichenPicker = false }
            )
            .presentationDetents([.fraction(0.68), .medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private var headerBar: some View {
        KelinPageHeader(
            title: screenTitle,
            onBack: onBack
        )
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            calendarSection
            dateSection
            timeAndGenderSection
        }
        .padding(16)
        .background(KelinColor.surfaceSecondary.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.3), radius: 14, y: 4)
    }

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "历法基准"))
                .kelinFont(KelinTypography.label)
                .foregroundStyle(KelinColor.textSecondary)
                .tracking(0.5)

            HStack(spacing: 4) {
                ForEach(WizardChartCalendarType.allCases) { type in
                    let isSelected = calendarType == type
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            calendarType = type
                            if type == .solar {
                                isLeapMonth = false
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: type.symbolName)
                                .font(.system(size: 14, weight: .semibold))
                            Text(type.title)
                                .kelinFont(KelinTypography.secondary)
                        }
                        .foregroundStyle(isSelected ? Color.white : KelinColor.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(KelinColor.accent)
                                    .shadow(color: KelinColor.accent.opacity(0.35), radius: 6)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(KelinColor.surfacePrimary.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            }
        }
    }

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(localized: "出生日期"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
                    .tracking(0.5)

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Text(String(localized: "闰月"))
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(calendarType == .lunar ? KelinColor.textSecondary : KelinColor.textSecondary.opacity(0.35))

                    Toggle("", isOn: $isLeapMonth)
                        .labelsHidden()
                        .toggleStyle(WizardMiniToggleStyle(tint: KelinColor.accent))
                        .disabled(calendarType != .lunar)
                }
                .opacity(calendarType == .lunar ? 1.0 : 0.35)
            }

            HStack(spacing: 10) {
                dateField(title: String(localized: "年份"), text: $yearText, unit: String(localized: "年"), maxLen: 4)
                dateField(title: String(localized: "月份"), text: $monthText, unit: String(localized: "月"), maxLen: 2)
                dateField(title: String(localized: "日期"), text: $dayText, unit: String(localized: "日"), maxLen: 2)
            }
        }
    }

    private func dateField(title: String, text: Binding<String>, unit: String, maxLen: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .kelinFont(KelinTypography.label)
                .foregroundStyle(KelinColor.textSecondary)

            HStack(alignment: .lastTextBaseline, spacing: 2) {
                TextField("", text: text)
                    .kelinFont(KelinTypography.pageTitle)
                    .foregroundStyle(KelinColor.textPrimary)
                    .keyboardType(.numberPad)
                    .onChange(of: text.wrappedValue) { _, newValue in
                        let filtered = newValue.filter { $0.isNumber }
                        if filtered.count > maxLen {
                            text.wrappedValue = String(filtered.prefix(maxLen))
                        } else if filtered != newValue {
                            text.wrappedValue = filtered
                        }
                    }

                Text(unit)
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(KelinColor.surfacePrimary.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        }
    }

    private var timeAndGenderSection: some View {
        HStack(spacing: 10) {
            Button {
                isShowingShichenPicker = true
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "出生时辰"))
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(KelinColor.textSecondary)

                    HStack(spacing: 4) {
                        Text("\(selectedShichen.name) (\(selectedShichen.timeRange))")
                            .kelinFont(KelinTypography.secondary)
                            .foregroundStyle(KelinColor.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        Spacer(minLength: 2)

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(KelinColor.textSecondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KelinColor.surfacePrimary.opacity(0.9))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                }
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "缘主性别"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
                    .padding(.horizontal, 4)

                HStack(spacing: 4) {
                    genderPill(for: .male)
                    genderPill(for: .female)
                }
                .padding(2)
                .background(KelinColor.surfaceSecondary.opacity(0.7))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(KelinColor.surfacePrimary.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            }
        }
    }

    private func genderPill(for item: WizardChartGender) -> some View {
        let isSelected = gender == item
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                gender = item
            }
        } label: {
            Text(item.title)
                .kelinFont(KelinTypography.label)
                .foregroundStyle(isSelected ? Color.white : KelinColor.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(KelinColor.accent)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    private var startButton: some View {
        Button {
            viewModel.yearText = yearText
            viewModel.monthText = monthText
            viewModel.dayText = dayText
            viewModel.hour = selectedShichen.hour
            viewModel.calendarType = calendarType
            viewModel.gender = gender
            viewModel.isLeapMonth = isLeapMonth && calendarType == .lunar
            guard let request = viewModel.prepareSubmission() else {
                return
            }
            onStart(request)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(variant == .ziwei ? Color(wizardHex: 0xFFDEB1) : Color(wizardHex: 0xFDE68A))

                Text(startButtonTitle)
                    .kelinFont(KelinTypography.cardTitle)
                    .foregroundStyle(Color.white)
                    .tracking(0.5)

                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
            }
            .frame(maxWidth: .infinity)
            .frame(height: variant == .ziwei ? 52 : 50)
            .background {
                LinearGradient(colors: startButtonGradient, startPoint: .leading, endPoint: .trailing)
            }
            .clipShape(RoundedRectangle(cornerRadius: variant == .ziwei ? 16 : 14, style: .continuous))
            .shadow(color: startButtonShadow, radius: 14, y: 4)
        }
        .buttonStyle(WizardFormPressStyle())
    }

    private var historySection: some View {
        VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(KelinColor.accentWarm)
                        .frame(width: 22, height: 22)
                        .background(KelinColor.accentWarm.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
                        .overlay {
                            RoundedRectangle(cornerRadius: 6).stroke(KelinColor.accentWarm.opacity(0.3), lineWidth: 1)
                        }

                    Text(String(localized: "历史档案"))
                        .kelinFont(KelinTypography.secondary)
                        .foregroundStyle(KelinColor.textPrimary)
                        .tracking(0.3)
                }

                Spacer(minLength: 8)

                HStack(spacing: 4) {
                    Circle()
                        .fill(KelinColor.accentWarm)
                        .frame(width: 5, height: 5)
                    Text(historyCountLabel)
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(KelinColor.textSecondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.04), in: Capsule())
                .overlay {
                    Capsule().stroke(Color.white.opacity(0.06), lineWidth: 1)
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
                            switch variant {
                            case .peach:
                                peachArchiveCard(peachArchive(item, index: index))
                            case .ziwei:
                                ziweiArchiveCard(ziweiArchive(item, index: index))
                            }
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

    private var historyCountLabel: String {
        "共 \(viewModel.items.count) 卷"
    }

    private func peachArchive(_ item: WizardReadingListItem, index: Int) -> WizardPeachArchive {
        let tones: [(Color, Color)] = [
            (KelinColor.accent, KelinColor.accentWarm),
            (KelinColor.accentCold, KelinColor.accent),
            (KelinColor.accentWarm, KelinColor.danger)
        ]
        let tone = tones[index % tones.count]
        return WizardPeachArchive(
            id: item.id.uuidString,
            pillar: "录",
            badge: "档",
            gender: gender,
            dateText: item.summary,
            omenText: WizardBirthChartRules.localMonthDayText(from: item.createdAt),
            accentTone: tone.0,
            secondaryTone: tone.1
        )
    }

    private func ziweiArchive(_ item: WizardReadingListItem, index: Int) -> WizardZiweiArchive {
        let tones = [KelinColor.accent, KelinColor.accentWarm, KelinColor.accentCold]
        return WizardZiweiArchive(
            id: item.id.uuidString,
            palaceLabel: "紫",
            starName: "微",
            gender: gender,
            dateText: item.summary,
            detailText: WizardBirthChartRules.localMonthDayText(from: item.createdAt),
            accentTone: tones[index % tones.count]
        )
    }

    private func peachArchiveCard(_ item: WizardPeachArchive) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [item.accentTone, item.secondaryTone], startPoint: .top, endPoint: .bottom))
                .frame(width: 4, height: 42)

            VStack(spacing: 1) {
                Text(item.pillar)
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(item.secondaryTone)
                Text(item.badge)
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(item.accentTone)
            }
            .frame(width: 40, height: 40)
            .background {
                LinearGradient(
                    colors: [item.accentTone.opacity(0.2), item.secondaryTone.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(item.accentTone.opacity(0.3), lineWidth: 1)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(String(localized: "历史档案"))
                        .kelinFont(KelinTypography.body)
                        .foregroundStyle(KelinColor.textPrimary)

                    Text(item.gender.shortTitle)
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(item.accentTone)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(item.accentTone.opacity(0.2), in: RoundedRectangle(cornerRadius: 4))
                }

                HStack(spacing: 6) {
                    Text("推演归档: \(item.dateText)")
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.75))

                    Text("•")
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(Color.white.opacity(0.2))

                    Text(item.omenText)
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(item.secondaryTone.opacity(0.95))
                }
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 12)
        .background {
            LinearGradient(
                colors: [Color(wizardHex: 0x171424), Color(wizardHex: 0x14121E)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        }
    }

    private func ziweiArchiveCard(_ item: WizardZiweiArchive) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(item.accentTone)
                .frame(width: 4, height: 42)

            VStack(spacing: 1) {
                Text(item.palaceLabel)
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(item.accentTone)
                Text(item.starName)
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textPrimary)
            }
            .frame(width: 44, height: 44)
            .background(KelinColor.accentSurface.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(item.accentTone.opacity(0.2), lineWidth: 1)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(String(localized: "历史档案"))
                        .kelinFont(KelinTypography.body)
                        .foregroundStyle(KelinColor.textPrimary)

                    Text(item.gender.shortTitle)
                        .kelinFont(KelinTypography.label)
                        .foregroundStyle(item.accentTone)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(item.accentTone.opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                }

                Text("推演归档: \(item.dateText) · \(item.detailText)")
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 12)
        .background(KelinColor.surfacePrimary.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        }
    }
}

#Preview("桃花表单") {
    WizardBirthChartFormView(
        viewModel: WizardPeachViewModel(service: MockWizardService()),
        variant: .peach,
        onBack: {},
        onStart: { _ in },
        onOpenRecord: { _ in }
    )
}

#Preview("紫微表单") {
    WizardBirthChartFormView(
        viewModel: WizardPeachViewModel(service: MockWizardService()),
        variant: .ziwei,
        onBack: {},
        onStart: { _ in },
        onOpenRecord: { _ in }
    )
}