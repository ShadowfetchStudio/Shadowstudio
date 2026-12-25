import Foundation
import XCTest
@testable import WireShadows

final class CrucibleR31Tests: XCTestCase {
    /// SS31-02: HTMLText.strip must not double-decode escaped entities such as `&amp;lt;`,
    /// `&amp;#39;`, or `&amp;mdash;`.
    func testHTMLTextStripDoesNotDoubleDecodeEscapedEntities() {
        XCTAssertEqual(HTMLText.strip("&amp;lt;script&amp;gt;"), "&lt;script&gt;")
        XCTAssertEqual(HTMLText.strip("Tom &amp;#39;s &amp;mdash; note"), "Tom &#39;s &mdash; note")
        XCTAssertEqual(HTMLText.strip("&amp;amp;"), "&amp;")
        XCTAssertEqual(HTMLText.strip("&amp;#x41;"), "&#x41;")
    }

    /// SS31-02: Standard HTML tags, named entities, and numeric entities continue to decode once.
    func testHTMLTextStripDecodesTagsAndEntitiesOnce() {
        XCTAssertEqual(
            HTMLText.strip("<p>Hello &amp; <b>world</b> &mdash; &#65; &#x42; &quot;ok&quot;</p>"),
            "Hello & world — A B \"ok\""
        )
    }
}
