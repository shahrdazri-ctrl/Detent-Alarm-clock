import Foundation
import Testing
@testable import DETENT

@Test func alarmSoundsInstalledAtBundleRoot() throws {
    let root = try #require(Bundle.main.resourceURL)
    for tone in AlarmTone.allCases {
        let url = root.appendingPathComponent(tone.bundleFilename)
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        #expect(data.prefix(4) == Data("caff".utf8))
    }
    #expect(Bundle.main.url(forResource: "Detent", withExtension: "storekit") == nil)
}
