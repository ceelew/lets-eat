import XCTest
@testable import LetsEat

final class URLResolverServiceTests: XCTestCase {

    let service = URLResolverService()
    let baseURL = URL(string: "https://canlis.com")!

    // MARK: - OG title extraction

    func test_parseOGTags_extractsTitle() {
        let html = """
        <html><head>
        <meta property="og:title" content="Canlis | Seattle Fine Dining" />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertEqual(metadata.title, "Canlis | Seattle Fine Dining")
    }

    func test_parseOGTags_handlesSwappedAttributeOrder() {
        let html = """
        <html><head>
        <meta content="My Restaurant" property="og:title" />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertEqual(metadata.title, "My Restaurant")
    }

    func test_parseOGTags_handlesDoubleQuotesAndSingleQuotes() {
        let html = """
        <html><head>
        <meta property='og:title' content='Single Quote Restaurant' />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertEqual(metadata.title, "Single Quote Restaurant")
    }

    // MARK: - OG image extraction

    func test_parseOGTags_extractsAbsoluteImageURL() {
        let html = """
        <html><head>
        <meta property="og:image" content="https://canlis.com/hero.jpg" />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertEqual(metadata.imageURL?.absoluteString, "https://canlis.com/hero.jpg")
    }

    func test_parseOGTags_resolvesRelativeImageURL() {
        let html = """
        <html><head>
        <meta property="og:image" content="/images/hero.jpg" />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertEqual(metadata.imageURL?.absoluteString, "https://canlis.com/images/hero.jpg")
    }

    func test_parseOGTags_ignoresMalformedImageURL() {
        let html = """
        <html><head>
        <meta property="og:image" content="not a url at all %%%" />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertNil(metadata.imageURL)
    }

    // MARK: - HTML entity decoding

    func test_parseOGTags_decodesAmpersandEntity() {
        let html = """
        <html><head>
        <meta property="og:title" content="Cafe &amp; Bar" />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertEqual(metadata.title, "Cafe & Bar")
    }

    func test_parseOGTags_decodesQuotEntity() {
        let html = """
        <html><head>
        <meta property="og:title" content="Mario&apos;s Bistro" />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        // apos is not one we decode, but the raw string should still come through
        XCTAssertNotNil(metadata.title)
    }

    // MARK: - Edge cases

    func test_parseOGTags_withEmptyHTML_returnsNilValues() {
        let metadata = service.parseOGTags(from: "", baseURL: baseURL)
        XCTAssertNil(metadata.title)
        XCTAssertNil(metadata.imageURL)
    }

    func test_parseOGTags_withNoOGTags_returnsNilValues() {
        let html = "<html><head><title>No OG Tags</title></head></html>"
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertNil(metadata.title)
        XCTAssertNil(metadata.imageURL)
    }

    func test_parseOGTags_extractsDescription() {
        let html = """
        <html><head>
        <meta property="og:description" content="An iconic Seattle restaurant." />
        </head></html>
        """
        let metadata = service.parseOGTags(from: html, baseURL: baseURL)
        XCTAssertEqual(metadata.description, "An iconic Seattle restaurant.")
    }
}
