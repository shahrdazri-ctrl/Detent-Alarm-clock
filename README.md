# DETENT
Tactile alarm clock for iPhone running iOS 26.1 or later.

Run `./Scripts/audit_codebase.sh`, then `xcodegen generate` and open DETENT.xcodeproj in Xcode 26.1 or later. Select the DETENT scheme and an iOS 26.1+ simulator. Use Product → Test to run both test bundles.

See [BUILD_LEDGER.md](BUILD_LEDGER.md) for milestone verification. Use a signed iPhone build to verify AlarmKit permissions, Lock Screen behavior and alarm audio.
