import SwiftUI

struct CraftMultilineTextField: View {
    @Binding var text: String
    let placeholder: String
    var minHeight: CGFloat = 88
    var usesURLKeyboard = false
    var focusedField: FocusState<TeachSkillField?>.Binding?
    var focusValue: TeachSkillField?

    var body: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text(placeholder)
                    .kelinFont(KelinTypography.body)
                    .foregroundStyle(KelinColor.textSecondary.opacity(0.55))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 8)
                    .allowsHitTesting(false)
            }
            if usesURLKeyboard {
                focusedEditor
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
            } else {
                focusedEditor
            }
        }
    }

    @ViewBuilder
    private var focusedEditor: some View {
        let editor = TextEditor(text: $text)
            .kelinFont(KelinTypography.body)
            .foregroundStyle(KelinColor.textPrimary)
            .textSelection(.enabled)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, -4)
            .frame(minHeight: minHeight, alignment: .topLeading)

        if let focusedField, let focusValue {
            editor.focused(focusedField, equals: focusValue)
        } else {
            editor
        }
    }
}
