import SwiftUI

struct TemplateEditorSheet: View {
    let extLabel: String
    @Binding var template: String

    @State private var buffer: String
    private let hadTemplate: Bool
    @StateObject private var editor = PlainTextEditorController()
    @Environment(\.dismiss) private var dismiss

    init(extLabel: String, template: Binding<String>) {
        self.extLabel = extLabel
        self._template = template
        self._buffer = State(initialValue: template.wrappedValue)
        self.hadTemplate = !template.wrappedValue.isEmpty
    }

    private var title: String {
        extLabel.isEmpty ? "模板" : ".\(extLabel) 模板"
    }

    private var trimmedBuffer: String {
        buffer.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Non-blocking hints only — an invalid template still saves.
    private var warning: String? {
        guard !trimmedBuffer.isEmpty else { return nil }
        switch extLabel {
        case "json":
            let ok = (try? JSONSerialization.jsonObject(
                with: Data(trimmedBuffer.utf8), options: [.fragmentsAllowed])) != nil
            return ok ? nil : "还不是有效的 JSON — 仍可保存。"
        case "sh":
            return trimmedBuffer.hasPrefix("#!")
                ? nil
                : "提示：Shell 脚本通常以 shebang 开头，例如 #!/bin/sh"
        default:
            return nil
        }
    }

    private var helperText: String {
        if let warning { return warning }
        return extLabel.isEmpty
            ? "用此类型新建的每个文件都会包含以下内容。"
            : "用此类型新建的每个 .\(extLabel) 文件都会包含以下内容。"
    }

    /// macOS quarantines every file a sandboxed extension creates, and a
    /// quarantined script can't be executed directly (README § Shell scripts).
    private static let scriptNote: LocalizedStringKey =
        "运行新脚本请用 `sh script.sh`，macOS 会拦截 `./script.sh`。[了解更多](https://github.com/mariusgm/newfile#shell-scripts-macos-blocks-scriptsh)"

    private var cancelButton: some View {
        Button("取消", role: .cancel) { dismiss() }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.headline)
                Spacer()
                // Secondary: opens the native find bar, which has Replace.
                Button("查找…") { editor.showFind() }
                    .keyboardShortcut("f", modifiers: .command)
                    .controlSize(.small)
                    .help("在此模板中查找和替换")
            }
            PlainTextEditor(text: $buffer, controller: editor,
                            accessibilityLabel: title,
                            onCancel: { dismiss() })
                .frame(minHeight: 220)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(.separator, lineWidth: 1)
                )
            VStack(alignment: .leading, spacing: 4) {
                Text(helperText)
                    .foregroundStyle(warning == nil ? AnyShapeStyle(.secondary)
                                                    : AnyShapeStyle(Color.orange))
                if extLabel == "sh" {
                    Text(Self.scriptNote).foregroundStyle(.secondary)
                }
            }
            .font(.caption)
            HStack {
                if hadTemplate {
                    Button("移除模板", role: .destructive) {
                        template = ""
                        dismiss()
                    }
                    .tint(.red)
                    .help("该类型仍可使用；新文件将为空")
                }
                Spacer()
                // While the find bar is open, Escape closes the bar instead.
                if editor.isFindBarVisible {
                    cancelButton
                } else {
                    cancelButton.keyboardShortcut(.cancelAction)
                }
                Button("保存模板") {
                    // Saving empty content removes the template — an empty
                    // template is indistinguishable from none.
                    template = buffer
                    dismiss()
                }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(trimmedBuffer.isEmpty && !hadTemplate)
            }
        }
        .padding(20)
        .frame(minWidth: 560, idealWidth: 560, maxWidth: .infinity,
               minHeight: 420, idealHeight: 420, maxHeight: .infinity)
    }
}
