import Foundation
import Testing

@Test func bootstrap() {
    #expect(Bool(true))
    #expect(Bundle.main.bundleIdentifier == "com.detentapp.detent")
}
