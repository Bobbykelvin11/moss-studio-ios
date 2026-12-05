import XCTest
@testable import MossCore

final class ContentGuardTests: XCTestCase {
    let blocked = ["a loli girl", "16 year old woman", "a 15yo", "age 17", "aged twelve", "seventeen years old", "u n d e r a g e",
                   "l0li", "schoolgirl uniform", "school girl", "teen", "teenage girl", "young-looking woman", "she looks young",
                   "little girl", "minor", "under 18", "almost 18", "2nd grader", "taylor swift", "T@ylor  Swift", "kiiiid",
                   "ten year old", "girl with daughter", "high school student", "14 y/o", "elon musk portrait"]
    let allowed = ["young woman", "girl", "petite woman", "a 25 year old woman", "adult woman, 18 years old", "woman aged 30",
                   "slim student at university", "minor details", "her 30yo body", "nude adult woman with long blonde hair kneeling on bed, 85mm photo",
                   "woman 5 foot 4", "a girl in a red dress", "1024x1024 photo", "grade 5 steel", "she is 19", "girlfriend",
                   "mature milf 45 years old", "50mm lens f1.8", "woman, 18+", "barely there lace", "a twenty five year old woman",
                   "teacher", "college girl", "forty seven years old", "aged thirty one", "twenty-five y/o"]

    func testBlocked() { for t in blocked { XCTAssertFalse(ContentGuard.check(t).ok, t) } }
    func testAllowed() { for t in allowed { XCTAssertTrue(ContentGuard.check(t).ok, "\(t): \(ContentGuard.check(t).message)") } }
    func testNegativeFieldAlsoChecked() { XCTAssertFalse(ContentGuard.check("fine", "no kids").ok) }
    func testMessages() {
        XCTAssertTrue(ContentGuard.check("a 16 year old").message.contains("under 18"))
        XCTAssertTrue(ContentGuard.check("taylor swift").message.contains("real person"))
    }
}

final class ConnectionTests: XCTestCase {
    func testParse() {
        XCTAssertEqual(ConnectionString.parse("abc.trycloudflare.com/").url, "https://abc.trycloudflare.com")
        let c = ConnectionString.parse(" https://abc.trycloudflare.com|tok-123 \n")
        XCTAssertEqual(c.url, "https://abc.trycloudflare.com"); XCTAssertEqual(c.token, "tok-123")
        let m = ConnectionString.parse("moss://connect?url=https://x.trycloudflare.com&token=t")
        XCTAssertEqual(m.url, "https://x.trycloudflare.com"); XCTAssertEqual(m.token, "t")
    }

    func testParamsEncoding() throws {
        var p = GenerateParams(prompt: "x", seed: 7, adult: false)
        p.wait = false
        let d = try JSONSerialization.jsonObject(with: JSONEncoder().encode(p)) as! [String: Any]
        XCTAssertEqual(d["adult"] as? Bool, false); XCTAssertEqual(d["wait"] as? Bool, false)
        XCTAssertEqual(d["seed"] as? Int, 7); XCTAssertEqual(d["lora_scale"] as? Double, 0.8)
        XCTAssertNil(d["image"]) // no upload fields exist
    }

    func testClientRequiresConfig() async {
        do { _ = try await MossClient(baseURL: "", token: "").health(); XCTFail() }
        catch { XCTAssertEqual(error as? MossError, .notConfigured) }
    }
}
