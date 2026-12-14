import Foundation

enum SeedPresets {
    static let builtIns: [FileTypeEntry] = [
        FileTypeEntry(ext: "txt",       baseName: "新建文本", displayName: "新建文本",     enabled: true,  isBuiltIn: true),
        FileTypeEntry(ext: "md",        baseName: "未命名",      displayName: "新建 Markdown",      enabled: false, isBuiltIn: true),
        FileTypeEntry(ext: "env",       baseName: "",              displayName: "新建 .env",          enabled: false, isBuiltIn: true),
        FileTypeEntry(ext: "json",      baseName: "data",          displayName: "新建 JSON",          enabled: false, isBuiltIn: true),
        FileTypeEntry(ext: "yml",       baseName: "config",        displayName: "新建 YAML",          enabled: false, isBuiltIn: true),
        FileTypeEntry(ext: "sh",        baseName: "script",        displayName: "新建 Shell 脚本",  enabled: false, isBuiltIn: true),
        FileTypeEntry(ext: "gitignore", baseName: "",              displayName: "新建 .gitignore",    enabled: false, isBuiltIn: true),
        FileTypeEntry(ext: "html",      baseName: "index",         displayName: "新建 HTML",          enabled: false, isBuiltIn: true),
        rtf,
    ]

    /// An empty .rtf isn't a valid RTF document (issue #4); `{\rtf1}` is the
    /// minimal header TextEdit opens as rich text. Existing stores get it via
    /// `SettingsStore.ensureBuiltIns`.
    static let rtf = FileTypeEntry(ext: "rtf", baseName: "未命名", displayName: "新建富文本",
                                   template: "{\\rtf1}", enabled: false, isBuiltIn: true)
}
