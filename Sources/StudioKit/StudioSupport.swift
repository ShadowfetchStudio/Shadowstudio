import Foundation

/// Help, issues and software updates apply to the whole Studio installation.
package enum StudioSupport {
    package static let repository = "ShadowfetchStudio/Shadowstudio"
    private static let root = URL(string: "https://github.com/\(repository)")!
    package static let guide = root.appending(path: "blob/main/docs/Guide.md")
    package static let shortcuts = URL(string: "#keyboard-shortcuts", relativeTo: guide)!.absoluteURL
    package static let changes = root.appending(path: "blob/main/CHANGELOG.md")
    package static let releases = root.appending(path: "releases")
    package static let issues = root.appending(path: "issues")
    /// The steps for a private report. GitHub's own form works only while the project has it turned on.
    package static let security = root.appending(path: "blob/main/SECURITY.md")
}
