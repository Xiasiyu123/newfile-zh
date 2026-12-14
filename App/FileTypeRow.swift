import SwiftUI

struct FileTypeRow: View {
    @Binding var entry: FileTypeEntry
    let onDelete: (() -> Void)?
    /// Supplied by the container; attaches drag-reorder to the handle only,
    /// so drags inside text fields never start a row move.
    let onReorderDrag: (() -> NSItemProvider)?
    /// Set while this row's extension field is invalid and Finder keeps using
    /// the last saved version; names that saved extension.
    var heldSavedExt: String? = nil

    @State private var showTemplateEditor = false
    @FocusState private var extFocused: Bool
    @FocusState private var baseNameFocused: Bool

    static let handleColumnWidth: CGFloat = 20
    static let toggleColumnWidth: CGFloat = 20
    static let templateColumnWidth: CGFloat = 56
    static let deleteColumnWidth: CGFloat = 24

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            fieldsRow
            if let extError {
                extErrorNotice(extError)
            } else if extFocused || baseNameFocused,
                      let preview = FilenameGenerator.preview(baseName: entry.baseName, ext: entry.ext) {
                filenamePreview(preview)
            }
        }
        .padding(.vertical, 4)
        .sheet(isPresented: $showTemplateEditor) {
            TemplateEditorSheet(extLabel: entry.ext, template: $entry.template)
        }
        .onAppear {
            // A just-added custom row (no extension yet) is ready to type into.
            // Set on the next run-loop turn: set during onAppear, the request
            // was dropped and focus fell to the window's first text field.
            if !entry.isBuiltIn && entry.ext.isEmpty {
                DispatchQueue.main.async { extFocused = true }
            }
        }
    }

    /// Shown for as long as the extension is invalid, whichever field has
    /// focus: what to fix, and what happens to the type until then. A red border
    /// on the field did this before, but the focus ring covered it, so the field
    /// turned red only after a click elsewhere.
    private func extErrorNotice(_ error: FileTypeEntry.ValidationError) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            // A row just added and still blank is unfinished, not wrong.
            if heldSavedExt != nil || !entry.ext.isEmpty {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.red)
                    .accessibilityHidden(true)
            }
            (Text(errorMessage(error) + " ") + consequence)
                .foregroundStyle(.secondary)
        }
        .font(.caption)
        .padding(.leading, Self.handleColumnWidth + 8 + Self.toggleColumnWidth + 8)
    }

    private var consequence: Text {
        guard let heldSavedExt else { return Text("在此之前，该类型不会保存。") }
        return Text("在此之前，访达继续使用 ")
            + Text(".\(heldSavedExt)").font(.system(.caption, design: .monospaced))
            + Text(".")
    }

    /// Secondary line, shown while the extension or filename field is being
    /// edited: the first file Finder would create from the current values.
    /// Same naming rule as the extension (FilenameGenerator.filename).
    private func filenamePreview(_ preview: FilenameGenerator.Preview) -> some View {
        (Text("将创建：")
         + Text(preview.filename).font(.system(.caption, design: .monospaced))
         + Text(preview.isHidden ? " · 隐藏文件" : ""))
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.leading, Self.handleColumnWidth + 8 + Self.toggleColumnWidth + 8)
            .help("如果同名文件已存在，新文件会自动加编号。")
            .accessibilityLabel(preview.isHidden
                ? "将创建 \(preview.filename)（隐藏文件）"
                : "将创建 \(preview.filename)")
    }

    private var fieldsRow: some View {
        HStack(spacing: 8) {
            dragHandle
                .frame(width: Self.handleColumnWidth)

            // Hidden visually; VoiceOver reads it.
            Toggle("在访达菜单中显示 \(entry.menuTitle)", isOn: $entry.enabled)
                .labelsHidden()
                .frame(width: Self.toggleColumnWidth)
                .disabled(!extIsValid)
                .help(extIsValid ? "在访达菜单中显示"
                                 : "请先输入有效的扩展名")

            extensionField
                .frame(width: 110, alignment: .leading)

            TextField(
                "菜单名称",
                text: $entry.displayName,
                prompt: Text(FileTypeEntry.derivedDisplayName(ext: entry.ext))
            )
            .textFieldStyle(.roundedBorder)
            .frame(maxWidth: .infinity)
            .help("访达菜单中显示的名称")

            TextField(
                "文件名",
                text: $entry.baseName,
                prompt: Text(entry.ext.isEmpty ? "文件名" : ".\(entry.ext)")
            )
            .textFieldStyle(.roundedBorder)
            .focused($baseNameFocused)
            .frame(maxWidth: .infinity)
            .help("新建文件的文件名。留空则创建点文件（隐藏文件）。")

            templateButton
                .frame(width: Self.templateColumnWidth)

            deleteColumn
                .padding(.leading, 4)
        }
    }

    @ViewBuilder
    private var dragHandle: some View {
        let handle = Image(systemName: "line.3.horizontal")
            .foregroundStyle(.tertiary)
            .help("拖动排序")
        if let onReorderDrag {
            handle.onDrag(onReorderDrag)
        } else {
            handle
        }
    }

    private var extIsValid: Bool { extError == nil }

    private var extError: FileTypeEntry.ValidationError? {
        guard !entry.isBuiltIn else { return nil }
        do {
            _ = try FileTypeEntry.validateExtension(entry.ext)
            return nil
        } catch {
            return error as? FileTypeEntry.ValidationError ?? .badCharacters
        }
    }

    private var templateButton: some View {
        Button(entry.template.isEmpty ? "添加…" : "编辑…") {
            showTemplateEditor = true
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .tint(entry.template.isEmpty ? nil : Color.accentColor)
        .help(entry.template.isEmpty ? "添加初始模板" : "编辑初始模板")
    }

    @ViewBuilder
    private var deleteColumn: some View {
        if let onDelete {
            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .frame(width: Self.deleteColumnWidth)
            .help("删除此自定义类型")
        } else {
            // Built-ins can be disabled but not deleted; keep column alignment.
            Color.clear.frame(width: Self.deleteColumnWidth, height: 16)
        }
    }

    @ViewBuilder
    private var extensionField: some View {
        if entry.isBuiltIn {
            HStack(spacing: 1) {
                Text(".").foregroundStyle(.secondary)
                Text(entry.ext)
            }
            .font(.system(.body, design: .monospaced))
            .padding(.leading, 7)
        } else {
            HStack(spacing: 2) {
                Text(".")
                    .foregroundStyle(.secondary)
                    .font(.system(.body, design: .monospaced))
                TextField("扩展名", text: $entry.ext)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                    .focused($extFocused)
                    .onChange(of: entry.ext) { newValue in
                        normalize(newValue)
                    }
                    .help("文件扩展名（字母、0-9、. _ -）")
            }
        }
    }

    /// Drops a typed leading dot or spaces once the extension is valid.
    private func normalize(_ value: String) {
        if let normalized = try? FileTypeEntry.validateExtension(value), normalized != entry.ext {
            entry.ext = normalized
        }
    }

    private func errorMessage(_ error: FileTypeEntry.ValidationError) -> String {
        switch error {
        case .empty: return "请输入扩展名。"
        case .tooLong: return "最多 16 个字符。"
        case .badCharacters: return "只能使用 A–Z、0–9、点、短横线和下划线。"
        }
    }
}
