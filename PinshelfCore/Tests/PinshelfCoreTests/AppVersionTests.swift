import Testing
@testable import PinshelfCore

@Suite("アプリの版")
struct AppVersionTests {
    @Test("1.0.0 より前は β 版")
    func beta() {
        #expect(AppVersion.isBeta("0.1.0"))
        #expect(AppVersion.isBeta("0.10.3"))
    }

    @Test("1.0.0 からは正式版")
    func release() {
        #expect(!AppVersion.isBeta("1.0.0"))
        #expect(!AppVersion.isBeta("2.3"))
    }

    @Test("読めない版は、β 版として扱わない")
    func unreadable() {
        #expect(!AppVersion.isBeta("—"))
    }
}
