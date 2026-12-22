import Foundation
import Testing
import StudioKit

@Test func supportLinksBelongToTheMergedApplication() {
    let root = "https://github.com/ShadowfetchStudio/Shadowstudio/"
    #expect(StudioSupport.guide.absoluteString == root + "blob/main/docs/Guide.md")
    #expect(StudioSupport.shortcuts.absoluteString == StudioSupport.guide.absoluteString + "#keyboard-shortcuts")
    #expect(StudioSupport.changes.absoluteString == root + "blob/main/CHANGELOG.md")
    #expect(StudioSupport.issues.absoluteString == root + "issues")
    #expect(StudioSupport.security.absoluteString == root + "security/advisories/new")
    #expect(StudioSupport.releases.absoluteString == root + "releases")
}
