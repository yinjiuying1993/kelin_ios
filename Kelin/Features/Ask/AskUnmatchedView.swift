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
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)

                    Text(
                        String(
                            localized:
                                "系统已如实记录本次寻访结果。你可以稍后再问，或调整提问方式；我们不会自动换另一只精灵重试。"
                        )
                    )
                    .font(.system(size: 15))
                    .foregroundStyle(KelinColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(localized: "你的提问"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KelinColor.textSecondary)
                        Text(question)
                            .font(.system(size: 15))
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
                    .font(.system(size: 17, weight: .semibold))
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
        ZStack {
            Text(String(localized: "寻访结果"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KelinColor.textSecondary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
    }
}
