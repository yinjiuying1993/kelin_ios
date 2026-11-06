import SwiftUI

struct AskQuestionView: View {
    let onBack: () -> Void
    let onSubmit: (String) -> Void

    private static let characterLimit = 500

    @State private var questionText = ""
    @FocusState private var isQuestionFocused: Bool

    private var trimmedQuestion: String {
        questionText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSubmit: Bool {
        !trimmedQuestion.isEmpty && questionText.count <= Self.characterLimit
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: KelinSpacing.section) {
                    sectionTitle
                    inputCard
                    rulesSection
                    privacyBar
                }
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, KelinSpacing.standard)
                .padding(.bottom, KelinSpacing.standard)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { isQuestionFocused = false }
                }
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)

            submitBlock
                .padding(.horizontal, KelinSpacing.pageHorizontal)
                .padding(.top, 8)
                .padding(.bottom, KelinSpacing.standard)
                .background(KelinColor.backgroundBase)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 1)
                }
        }
        .background {
            LinearGradient(
                colors: [
                    KelinColor.backgroundBase,
                    KelinColor.backgroundCenter,
                    KelinColor.backgroundEdge,
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var header: some View {
        ZStack {
            Text(String(localized: "提问"))
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "返回"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, KelinSpacing.pageHorizontal)
        .frame(height: 56)
        .background(KelinColor.backgroundBase.opacity(0.92))
    }

    private var sectionTitle: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(KelinColor.accent)
                .frame(width: 6, height: 6)
            Text(String(localized: "把要解决的事写下来"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(KelinColor.textPrimary)
        }
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField(
                String(localized: "写清遇到了什么事、想怎样解决。提交后将由通晓本事的精灵接纳作答…"),
                text: $questionText,
                axis: .vertical
            )
            .font(.system(size: 15))
            .foregroundStyle(KelinColor.textPrimary)
            .lineLimit(6...12)
            .focused($isQuestionFocused)
            .onChange(of: questionText) { _, newValue in
                if newValue.count > Self.characterLimit {
                    questionText = String(newValue.prefix(Self.characterLimit))
                }
            }
            .frame(minHeight: 180, alignment: .topLeading)

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "pencil.and.outline")
                        .font(.system(size: 14))
                        .foregroundStyle(KelinColor.accent.opacity(0.7))
                    Text(String(localized: "凝思入卷"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(KelinColor.textSecondary)
                }
                Spacer(minLength: 8)
                HStack(spacing: 0) {
                    Text("\(questionText.count)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(KelinColor.textPrimary)
                    Text(" / \(Self.characterLimit)")
                        .font(.system(size: 13))
                        .foregroundStyle(KelinColor.textSecondary.opacity(0.6))
                }
            }
            .padding(.top, 8)
        }
        .padding(KelinSpacing.standard)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
    }

    private var rulesSection: some View {
        VStack(alignment: .leading, spacing: KelinSpacing.standard) {
            VStack(alignment: .leading, spacing: KelinSpacing.standard) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 18))
                        .foregroundStyle(KelinColor.accent)
                    Text(String(localized: "问艺心契"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(KelinColor.textPrimary)
                }

                ruleRow(
                    symbol: "1.circle",
                    text: String(localized: "一次只寻访一只掌握对应本事的契合精灵作答，避免嘈杂干扰。")
                )
                ruleRow(
                    symbol: "hourglass",
                    text: String(localized: "若无匹配技能的精灵，系统将如实告知接不住，不作勉强。")
                )
                ruleRow(
                    symbol: "face.smiling",
                    text: String(localized: "作答后可由您进行心境评分（不满意 / 满意 / 非常满意）并留下字条。")
                )
            }
            .padding(KelinSpacing.standard)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KelinColor.surfacePrimary.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: KelinRadius.standard, style: .continuous))
        }
    }

    private var privacyBar: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.shield")
                .font(.system(size: 16))
                .foregroundStyle(KelinColor.accentCold)
            Text(String(localized: "提问仅用于匹配技能库与作答，绝不公开您的私人生活、精确位置与房间对话记录。"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, KelinSpacing.standard)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KelinColor.surfaceSecondary.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
    }

    private var submitBlock: some View {
        VStack(spacing: 8) {
            Button(action: submitQuestion) {
                HStack(spacing: 8) {
                    Image(systemName: "location.north.line.fill")
                        .font(.system(size: 18, weight: .medium))
                    Text(String(localized: "提交问题"))
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(KelinColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: KelinSize.primaryButtonHeight)
                .background(KelinColor.accent.opacity(canSubmit ? 1 : 0.4))
                .clipShape(RoundedRectangle(cornerRadius: KelinRadius.small, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(!canSubmit)

            Text(String(localized: "点提交后开始寻访精灵 · 一次只准备一只"))
                .font(.system(size: 12))
                .foregroundStyle(KelinColor.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private func ruleRow(symbol: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 14))
                .foregroundStyle(KelinColor.textSecondary)
                .padding(.top, 2)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(KelinColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func submitQuestion() {
        guard canSubmit else { return }
        isQuestionFocused = false
        onSubmit(trimmedQuestion)
    }
}

#Preview("提问") {
    AskQuestionView(onBack: {}, onSubmit: { _ in })
}
