# AGENTS.md — DETENT Single-Agent Operating Rules

1. SINGLE AGENT ONLY: Never spawn subagents, worker agents, or parallel delegated tasks.
2. TARGET STACK: Pure native iOS 26.1+, Swift 6.0 (`SWIFT_STRICT_CONCURRENCY=complete`, `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`), SwiftUI, SwiftData+CloudKit, AlarmKit, ActivityKit, WidgetKit, AppIntents, CoreHaptics, AVAudioEngine, Metal, StoreKit 2. ZERO third-party SwiftPM/CocoaPods dependencies.
3. PROJECT GENERATION: Never hand-edit `.pbxproj`. Always edit `project.yml` and let `xcodegen generate` produce `DETENT.xcodeproj`.
4. SOUNDS IN MAIN BUNDLE ROOT: All 6 `.caf` alarm tones MUST copy flat to `DETENT.app/<tone>.caf` so `AlarmKit` resolves `AlertSound.named("<tone>.caf")` when the app is terminated.
5. STOREKIT FILE ISOLATION: `Config/Detent.storekit` MUST have `buildPhase: none` on `DETENT` and `buildPhase: resources` on `DETENTTests`.
6. SWIFT 6 DATA ISOLATION: Never pass `@Model` SwiftData objects across actor boundaries; map to `Sendable` DTOs (`AlarmDescriptor`, `WakeLogSnapshot`) first.
7. ALARMKIT SAFETY INVARIANT: Never cancel or reschedule an alarm currently in `.alerting` state. Only stop an active alarm inside `ActiveDisarmContainerView.completeDisarm(...)`.
8. CI VERIFICATION: Every milestone `M0`–`M11` MUST pass `./Scripts/audit_codebase.sh` locally AND finish 100% GREEN on `.github/workflows/ios-ci.yml` (`macos-26` + Xcode 26.1+) via the GitHub Plugin before moving to the next milestone.
9. ANTI-SLOP BAN: Zero `TODO`, `FIXME`, `print(`, `fatalError("Not implemented")`, AI copy, weekly subscription traps, or stock `DatePicker` alarm pickers.
