import SwiftUI

struct WizardPeachView: View {
    @Bindable var viewModel: WizardPeachViewModel
    var title: String = String(localized: "桃花")
    let onBack: () -> Void
    let onStart: (WizardBirthChartRequest) -> Void
    let onOpenRecord: (UUID) -> Void

    @State private var isShowingHourPicker = false

    var body: some View {
        VStack(spacing: 0) {
            KelinPageHeader(
                title: title,
                backTitle: String(localized: "巫师页"),
                onBack: onBack
            )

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
        .sheet(isPresented: $isShowingHourPicker) {
            WizardHourPickerSheet(
                selected: viewModel.hour,
                onSelect: { hour in
                    viewModel.hour = hour
                    isShowingHourPicker = false
                },
                onDismiss: { isShowingHourPicker = false }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            calendarSection
            dateSection
            hourSection
            genderSection
        }
        .padding(16)
        .background(KelinColor.surfaceSecondary)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "历法"))
                .kelinFont(KelinTypography.label)
                .foregroundStyle(KelinColor.textSecondary)

            HStack(spacing: 4) {
                ForEach(WizardChartCalendarType.allCases) { type in
                    let isSelected = viewModel.calendarType == type
                    Button {
                        viewModel.onCalendarChanged(type)
                    } label: {
                        Text(type.title)
                            .kelinFont(KelinTypography.secondary)
                            .foregroundStyle(isSelected ? Color.white : KelinColor.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(KelinColor.accent)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(KelinColor.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(localized: "出生日期"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
                Spacer(minLength: 8)
                if viewModel.calendarType == .lunar {
                    HStack(spacing: 6) {
                        Text(String(localized: "闰月"))
                            .kelinFont(KelinTypography.label)
                            .foregroundStyle(
                                viewModel.leapMonthAvailable
                                    ? KelinColor.textSecondary
                                    : KelinColor.textSecondary.opacity(0.35)
                            )
                        Toggle("", isOn: Binding(
                            get: { viewModel.isLeapMonth },
                            set: { viewModel.isLeapMonth = $0 }
                        ))
                        .labelsHidden()
                        .toggleStyle(WizardMiniToggleStyle(tint: KelinColor.accent))
                        .disabled(!viewModel.leapMonthAvailable)
                    }
                    .opacity(viewModel.leapMonthAvailable ? 1 : 0.45)
                }
            }

            HStack(spacing: 10) {
                dateField(
                    title: String(localized: "年"),
                    text: Binding(
                        get: { viewModel.yearText },
                        set: {
                            viewModel.yearText = $0
                            viewModel.onYearOrMonthChanged()
                        }
                    ),
                    maxLen: 4
                )
                dateField(
                    title: String(localized: "月"),
                    text: Binding(
                        get: { viewModel.monthText },
                        set: {
                            viewModel.monthText = $0
                            viewModel.onYearOrMonthChanged()
                        }
                    ),
                    maxLen: 2
                )
                dateField(
                    title: String(localized: "日"),
                    text: Binding(
                        get: { viewModel.dayText },
                        set: { viewModel.dayText = $0 }
                    ),
                    maxLen: 2
                )
            }
        }
    }

    private func dateField(title: String, text: Binding<String>, maxLen: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .kelinFont(KelinTypography.label)
                .foregroundStyle(KelinColor.textSecondary)
            TextField("", text: text)
                .kelinFont(KelinTypography.pageTitle)
                .foregroundStyle(KelinColor.textPrimary)
                .keyboardType(.numberPad)
                .onChange(of: text.wrappedValue) { _, newValue in
                    let filtered = newValue.filter(\.isNumber)
                    text.wrappedValue = String(filtered.prefix(maxLen))
                }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var hourSection: some View {
        Button {
            isShowingHourPicker = true
        } label: {
            HStack {
                Text(String(localized: "时刻"))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
                Spacer(minLength: 8)
                Text(viewModel.hour.map { "\($0)时" } ?? String(localized: "选择"))
                    .kelinFont(KelinTypography.secondary)
                    .foregroundStyle(viewModel.hour == nil ? KelinColor.textSecondary : KelinColor.textPrimary)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(KelinColor.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(KelinColor.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var genderSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "性别"))
                .kelinFont(KelinTypography.label)
                .foregroundStyle(KelinColor.textSecondary)

            HStack(spacing: 4) {
                ForEach(WizardChartGender.allCases) { item in
                    let isSelected = viewModel.gender == item
                    Button {
                        viewModel.gender = item
                    } label: {
                        Text(item.title)
                            .kelinFont(KelinTypography.secondary)
                            .foregroundStyle(isSelected ? Color.white : KelinColor.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(KelinColor.accent)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(KelinColor.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private var startButton: some View {
        let enabled = viewModel.canStart
        return Button {
            guard let request = viewModel.prepareSubmission() else {
                return
            }
            onStart(request)
        } label: {
            Text(String(localized: "开始"))
                .kelinFont(KelinTypography.cardTitle)
                .foregroundStyle(enabled ? Color.white : KelinColor.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(enabled ? KelinColor.accent : KelinColor.surfaceSecondary)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(WizardFormPressStyle())
        .disabled(!enabled)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if viewModel.items.isEmpty {
                Text(String(localized: "还没有记录"))
                    .kelinFont(KelinTypography.secondary)
                    .foregroundStyle(KelinColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.items) { item in
                        Button {
                            onOpenRecord(item.id)
                        } label: {
                            historyRow(item)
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

    private func historyRow(_ item: WizardReadingListItem) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.summary)
                    .kelinFont(KelinTypography.body)
                    .foregroundStyle(KelinColor.textPrimary)
                    .lineLimit(1)
                Text(WizardBirthChartRules.localMonthDayText(from: item.createdAt))
                    .kelinFont(KelinTypography.label)
                    .foregroundStyle(KelinColor.textSecondary)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(KelinColor.textSecondary)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .contentShape(Rectangle())
    }
}

struct WizardHourPickerSheet: View {
    let selected: Int?
    let onSelect: (Int) -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(String(localized: "取消"), action: onDismiss)
                    .kelinFont(KelinTypography.secondary)
                    .foregroundStyle(KelinColor.textSecondary)
                Spacer()
                Text(String(localized: "选择时刻"))
                    .kelinFont(KelinTypography.cardTitle)
                    .foregroundStyle(KelinColor.textPrimary)
                Spacer()
                Color.clear.frame(width: 40, height: 1)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            ScrollView {
                VStack(spacing: 6) {
                    ForEach(0..<24, id: \.self) { hour in
                        let isSelected = selected == hour
                        Button {
                            onSelect(hour)
                        } label: {
                            HStack {
                                Text("\(hour)时")
                                    .kelinFont(KelinTypography.secondary)
                                    .foregroundStyle(KelinColor.textPrimary)
                                Spacer()
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(KelinColor.accent)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(
                                isSelected ? KelinColor.accentSurface : Color.clear,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .background(KelinColor.surfaceSecondary)
    }
}
