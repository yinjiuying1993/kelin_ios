import SwiftUI

struct AskUnmatchedView: View {
    let question: String
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: KelinSpacing.section) {
                    Text(String(localized: "暂时没有精灵能接住这个问题"))
                        .kelinFont(KelinTypography.pageTitle)
                        .foregroundStyle(KelinColor.textPrimary)

                    Text(
                        String(
                            localized:
                                "系统已如实记录本次寻访结果。你可以稍后再问，或调整提问方式；我们不会自动换另一只精灵重试。"
                        )
                    )
                    .kelinFont(KelinTypography.body)
                    .foregroundStyle(KelinColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(localized: "你的提问"))
                            .kelinFont(KelinTypography.label)
                            .foregroundStyle(KelinColor.textSecondary)
                        Text(question)
                            .kelinFont(KelinTypography.body)
                            .foregroundStyle(KelinColor.textPrimary)
                            .padding(KelinSpacing.standard)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(KelinColor.surfacePrimary)
                            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
                    }
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.section)
            }
            .scrollIndicators(.hidden)

            Button(action: onBack) {
                Text(String(localized: "返回问艺"))
                    .kelinFont(KelinTypography.cardTitle)
                    .foregroundStyle(KelinColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: KelinSize.primaryButtonHeight)
                    .background(KelinColor.accent)
                    .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, KelinSpacing.pageHorizontal)
            .padding(.bottom, KelinSpacing.section)
        }
        .background(KelinColor.backgroundBase)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var header: some View {
        KelinPageHeader(
            title: String(localized: "寻访结果"),
            onBack: onBack
        )
    }
}
