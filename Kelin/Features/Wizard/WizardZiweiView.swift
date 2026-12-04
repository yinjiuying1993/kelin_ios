import SwiftUI

struct WizardZiweiResultView: View {
    @Bindable var viewModel: WizardPeachViewModel
    let readingID: UUID
    let onBack: () -> Void

    @State private var reading: WizardZiweiReading?
    @State private var loadError: AppError?

    private var pillars: [(title: String, stem: String)] {
        guard let reading else { return [] }
        return [
            (String(localized: "年柱"), reading.pillars.year),
            (String(localized: "月柱"), reading.pillars.month),
            (String(localized: "日柱"), reading.pillars.day),
            (String(localized: "时柱"), reading.pillars.hour)
        ]
    }

    private var sections: [(title: String, body: String)] {
        guard let reading else { return [] }
        return [
            (String(localized: "婚姻"), WizardBirthChartRules.displaySectionText(reading.marriage).text),
            (String(localized: "事业"), WizardBirthChartRules.displaySectionText(reading.career).text),
            (String(localized: "财运"), WizardBirthChartRules.displaySectionText(reading.wealth).text)
        ]
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    calendarLine
                    pillarCard
                        .padding(.bottom, 16)
                    VStack(spacing: 16) {
                        ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                            readingCard(title: section.title, body: section.body)
                        }
                    }
                    sparkle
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

    private var header: some View {
        KelinPageHeader(
            title: String(localized: "紫微"),
            backTitle: String(localized: "巫师"),
            onBack: onBack
        )
    }

    private var calendarLine: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(KelinColor.accent)
                .frame(width: 6, height: 6)
            Text(reading.map {
                WizardBirthChartRules.calendarGenderLine(calendar: $0.calendar, leapMonth: $0.leapMonth, gender: $0.gender)
            } ?? "")
                .font(.system(size: 15))
                .foregroundStyle(KelinColor.textSecondary)
                .tracking(0.4)
            Spacer(minLength: 0)
        }
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    private var pillarCard: some View {
        HStack(spacing: 8) {
            ForEach(Array(pillars.enumerated()), id: \.offset) { _, pillar in
                VStack(spacing: 4) {
                    Text(pillar.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                    Text(pillar.stem)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .tracking(2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.horizontal, 4)
                .background(KelinColor.surfaceSecondary.opacity(0.4), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background {
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(KelinColor.surfacePrimary)
                Circle()
                    .fill(KelinColor.accentSurface.opacity(0.4))
                    .frame(width: 96, height: 96)
                    .blur(radius: 24)
                    .offset(x: 24, y: 24)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 1, y: 1)
    }

    private func readingCard(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
            Text(body)
                .font(.system(size: 15))
                .foregroundStyle(Color(wizardHex: 0xE5E0EC))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var sparkle: some View {
        HStack(spacing: 12) {
            WizardZiweiSparkle()
                .fill(KelinColor.accent.opacity(0.5))
                .frame(width: 24, height: 24)
            LinearGradient(
                colors: [.clear, Color(wizardHex: 0x474554), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 64, height: 1)
            Circle()
                .fill(KelinColor.textSecondary)
                .frame(width: 4, height: 4)
            LinearGradient(
                colors: [.clear, Color(wizardHex: 0x474554), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 64, height: 1)
            WizardZiweiSparkle()
                .fill(KelinColor.accent.opacity(0.5))
                .frame(width: 24, height: 24)
        }
        .opacity(0.6)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private var footerNote: some View {
        HStack(spacing: 6) {
            Image(systemName: "archivebox")
                .font(.system(size: 13, weight: .regular))
            Text(String(localized: "结果已录入巫师档案 · 随时回溯"))
                .font(.system(size: 13))
        }
        .foregroundStyle(KelinColor.textSecondary)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 24)
    }
}

private struct WizardZiweiSparkle: Shape {
    func path(in rect: CGRect) -> Path {
        let scaleX = rect.width / 24
        let scaleY = rect.height / 24
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * scaleX, y: rect.minY + y * scaleY)
        }
        var path = Path()
        path.move(to: point(12, 2))
        path.addLine(to: point(13.5, 9.5))
        path.addLine(to: point(21, 11))
        path.addLine(to: point(13.5, 12.5))
        path.addLine(to: point(12, 20))
        path.addLine(to: point(10.5, 12.5))
        path.addLine(to: point(3, 11))
        path.addLine(to: point(10.5, 9.5))
        path.closeSubpath()
        return path
    }
}

private extension WizardZiweiResultView {
    func load() async {
        if let cached = viewModel.cachedZiweiReading(id: readingID) {
            reading = cached
            return
        }
        do {
            reading = try await viewModel.loadZiweiDetail(id: readingID)
            loadError = nil
        } catch let error as AppError {
            loadError = error
        } catch {
            loadError = .unknown(requestID: "")
        }
    }
}

