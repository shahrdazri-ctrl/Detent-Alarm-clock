# DETENT
Tactile alarm clock for iPhone running iOS 26.1 or later.

Run `./Scripts/audit_codebase.sh`, then `xcodegen generate` and open DETENT.xcodeproj in Xcode 26.1 or later. Select the DETENT scheme and an iOS 26.1+ simulator. Use Product → Test to run both test bundles.

See [BUILD_LEDGER.md](BUILD_LEDGER.md) for milestone verification. The console milestone supports editing and previews. Live OS scheduling requires the AlarmKit milestone.
