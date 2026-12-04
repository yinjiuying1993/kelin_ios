import SwiftUI

struct WizardPeachResultView: View {
  @Bindable var viewModel: WizardPeachViewModel
  let readingID: UUID
  let onBack: () -> Void

  @State private var reading: WizardPeachBlossomReading?
  @State private var loadError: AppError?

  private var pillars: [Pillar] {
    guard let reading else { return [] }
    return [
      Pillar(title: String(localized: "年柱"), stem: reading.pillars.year, highlighted: false),
      Pillar(title: String(localized: "月柱"), stem: reading.pillars.month, highlighted: false),
      Pillar(title: String(localized: "日柱"), stem: reading.pillars.day, highlighted: true),
      Pillar(title: String(localized: "时柱"), stem: reading.pillars.hour, highlighted: false)
    ]
  }

  private var sections: [ReadingSection] {
    guard let reading else { return [] }
    return [
      ReadingSection(title: String(localized: "格局"), body: shown(reading.pattern), bar: [KelinColor.accent, KelinColor.accent]),
      ReadingSection(title: String(localized: "日主五行纳音"), body: shown(reading.dayMaster), bar: [KelinColor.accentCold, KelinColor.accent]),
      ReadingSection(title: String(localized: "姻缘"), body: shown(reading.marriage), bar: [Color(wizardHex: 0xFF9BB2), KelinColor.accent]),
      ReadingSection(title: String(localized: "财运"), body: shown(reading.wealth), bar: [KelinColor.accentWarm, Color(wizardHex: 0xC38404)]),
      ReadingSection(title: String(localized: "事业"), body: shown(reading.career), bar: [KelinColor.accentCold, KelinColor.accent])
    ]
  }

  private func shown(_ value: String) -> String {
    WizardBirthChartRules.displaySectionText(value).text
  }

  var body: some View {
    VStack(spacing: 0) {
      header
      ScrollView {
        VStack(spacing: 16) {
          pillarCard
          ForEach(sections) { section in
            readingCard(section)
          }
          footerMark
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .padding(.top, 16)
        .padding(.bottom, 32)
      }
      .scrollIndicators(.hidden)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background {
      RadialGradient(
        colors: [
          Color(wizardHex: 0x171B28),
          KelinColor.backgroundBase,
          KelinColor.backgroundEdge
        ],
        center: UnitPoint(x: 0.5, y: 0.12),
        startRadius: 20,
        endRadius: 520
      )
      .ignoresSafeArea()
    }
    .toolbar(.hidden, for: .navigationBar)
    .navigationBarBackButtonHidden(true)
    .task(id: readingID) {
      await load()
    }
  }

  private var header: some View {
    KelinPageHeader(
      title: String(localized: "桃花"),
      onBack: onBack
    )
  }

  private var pillarCard: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack(spacing: 8) {
        Circle()
          .fill(KelinColor.accent)
          .frame(width: 6, height: 6)
        Text(reading.map {
          WizardBirthChartRules.calendarGenderLine(calendar: $0.calendar, leapMonth: $0.leapMonth, gender: $0.gender)
        } ?? "")
          .font(.system(size: 13))
          .foregroundStyle(KelinColor.textSecondary)
          .tracking(2)
          .lineLimit(1)
        Spacer(minLength: 0)
      }

      HStack(alignment: .top, spacing: 8) {
        ForEach(pillars) { pillar in
          VStack(spacing: 4) {
            Text(pillar.title)
              .font(.system(size: 11, weight: .medium))
              .foregroundStyle(pillar.highlighted ? KelinColor.primaryTint : KelinColor.textSecondary)
              .lineLimit(1)
            Text(pillar.stem)
              .font(.system(size: 20, weight: .semibold))
              .foregroundStyle(KelinColor.textPrimary)
              .tracking(1)
              .lineLimit(1)
              .minimumScaleFactor(0.7)
          }
          .frame(maxWidth: .infinity)
          .padding(.vertical, 12)
          .background(
            pillar.highlighted ? KelinColor.accent.opacity(0.1) : Color.white.opacity(0.02),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
          )
          .overlay {
            if pillar.highlighted {
              RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(KelinColor.accent.opacity(0.2), lineWidth: 1)
            }
          }
        }
      }
      .padding(.top, 8)
      .overlay(alignment: .top) {
        Rectangle()
          .fill(Color.white.opacity(0.05))
          .frame(height: 1)
      }
    }
    .padding(16)
    .background(KelinColor.surfacePrimary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 16, style: .continuous)
        .stroke(Color.white.opacity(0.08), lineWidth: 1)
    }
    .shadow(color: Color.black.opacity(0.4), radius: 16, y: 4)
  }

  private func readingCard(_ section: ReadingSection) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 10) {
        Capsule()
          .fill(
            LinearGradient(colors: section.bar, startPoint: .top, endPoint: .bottom)
          )
          .frame(width: 4, height: 16)
        Text(section.title)
          .font(.system(size: 15, weight: .semibold))
          .foregroundStyle(KelinColor.textPrimary)
          .tracking(0.4)
      }
      Text(section.body)
        .font(.system(size: 15))
        .foregroundStyle(Color(wizardHex: 0xD8DEE9))
        .lineSpacing(4)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(KelinColor.surfacePrimary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 16, style: .continuous)
        .stroke(Color.white.opacity(0.07), lineWidth: 1)
    }
    .shadow(color: Color.black.opacity(0.35), radius: 12, y: 2)
  }

  private var footerMark: some View {
    HStack(spacing: 8) {
      Circle().fill(KelinColor.textSecondary).frame(width: 4, height: 4)
      Text(String(localized: "象数由心 · 幽微自现"))
        .font(.system(size: 11))
        .foregroundStyle(KelinColor.textSecondary)
        .tracking(3)
      Circle().fill(KelinColor.textSecondary).frame(width: 4, height: 4)
    }
    .opacity(0.5)
    .frame(maxWidth: .infinity)
    .padding(.top, 8)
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
}

private struct Pillar: Identifiable {
  let title: String
  let stem: String
  let highlighted: Bool
  var id: String { title }
}

private struct ReadingSection: Identifiable {
  let title: String
  let body: String
  let bar: [Color]
  var id: String { title }
}

#Preview("桃花结果") {
  WizardPeachResultView(
    viewModel: WizardPeachViewModel(service: MockWizardService()),
    readingID: UUID(),
    onBack: {}
  )
}
