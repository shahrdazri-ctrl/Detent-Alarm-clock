<p align="center">
  <img src="Docs/Images/detent.svg" width="100%" alt="DETENT — A tactile alarm clock for iPhone">
</p>

<p align="center">
  <a href="https://github.com/shahrdazri-ctrl/Detent-Alarm-clock/actions/workflows/ios-ci.yml"><img src="https://github.com/shahrdazri-ctrl/Detent-Alarm-clock/actions/workflows/ios-ci.yml/badge.svg?branch=main" alt="iOS build, tests and visual audit"></a>
</p>

<p align="center">
  <a href="#the-console">Console</a> &nbsp;·&nbsp;
  <a href="#three-ways-to-wake-up">Disarm</a> &nbsp;·&nbsp;
  <a href="#at-your-bedside">Dock</a> &nbsp;·&nbsp;
  <a href="#build-and-run">Build</a>
</p>

Turn the dial, feel each click, and flip the switch to arm **DETENT**. In the morning, open **Disarm** to crack a combination, follow a sequence of lights, or hold two pads steady.

<p align="center">
  <img src="Docs/Images/chalk.webp" width="32%" alt="Dieter Chalk console with a 7:30 AM weekday alarm, orange weekday keys and a silver dial">
  <img src="Docs/Images/graphite.webp" width="32%" alt="Matte Graphite console with a dark dial and yellow controls">
  <img src="Docs/Images/amber.webp" width="32%" alt="Field Amber console with a night shift alarm and crescent moon">
</p>

## The console

- **Set the time.** Turn the wheel in five-minute steps. Tap its center for one-minute adjustments. In 12-hour mode, tap the digits to switch AM and PM.
- **Choose the days.** Press the weekday keys to set a repeat schedule. Clear all seven for a one-time alarm.
- **Make it yours.** Pick a chime, practice the disarm sequence, and set a snooze limit. The scene behind the glass follows the time you select.
- **Arm it.** Slide the switch up and check the countdown. With permission, Apple’s AlarmKit schedules the alert even when DETENT is closed.

## Three ways to wake up

<p align="center">
  <img src="Docs/Images/safe.webp" width="32%" alt="Safe-Cracker practice screen with a combination dial and a clockwise target">
  <img src="Docs/Images/breakers.webp" width="32%" alt="Breaker Panel with the next switch illuminated">
  <img src="Docs/Images/hold.webp" width="32%" alt="Dual-Hold with two thumb pads and a circular progress gauge">
</p>

| Mode | What to do |
| --- | --- |
| **Safe-Cracker** | Turn slowly toward each target and reverse direction when the tumbler locks. |
| **Breaker Panel** | Tap the lit switches in order. On the hardest setting, watch the sequence and repeat it from memory. |
| **Dual-Hold** | Keep both thumbs on the pads until the gauge fills. Difficulty sets the hold time from 3 to 7.5 seconds. |

**Wake Check** asks for a second confirmation five minutes after disarm. Miss the 90-second window and a backup alarm rings. For an emergency mute during disarm, hold the corner bolt for 12 seconds. This breaks the first-ring streak.

## At your bedside

<p align="center">
  <img src="Docs/Images/dock.webp" width="88%" alt="Landscape nightstand clock with large amber digits on black and the next alarm below">
</p>

Turn your iPhone sideways to open the dock. Swipe vertically to dim the clock and tap to bring back the controls. The digits move slightly each minute. **Wind Down** mixes brown noise, rain, and fan hum with a fade-out of 15, 30, 45, or 60 minutes.

<p align="center">
  <img src="Docs/Images/mixer.webp" width="32%" alt="Wind Down with individual faders for brown noise, rain and fan">
  <img src="Docs/Images/history.webp" width="32%" alt="Wake history showing a first-ring streak, disarm times and the 90-day grid">
  <img src="Docs/Images/settings.webp" width="32%" alt="Settings showing all four finishes, including OP-1 Silver">
</p>

**Wake history** records your first-ring streak, fastest disarm, and average time. Tap a day in the 90-day grid to inspect it, or share a summary card. Alarms and history use local storage with optional private iCloud sync.

## Free and Pro

| | Free | [DETENT Pro](Docs/Images/pro.webp) |
| --- | --- | --- |
| Alarms | One | Unlimited |
| Finishes | Dieter Chalk | All four, with matching Home Screen icons |
| Chimes | Dieter Pulse and Warm Marimba | All six |
| Disarm | Safe-Cracker | All three modes and Wake Check |
| Wind Down | 15-second preview | Full mixer and timer |

<details>
<summary><strong>See setup, OP-1 Silver, and the morning report</strong></summary>

<p align="center">
  <img src="Docs/Images/setup.webp" width="32%" alt="First launch showing how to change the time with the dial">
  <img src="Docs/Images/silver.webp" width="32%" alt="OP-1 Silver console with a blue landscape and red weekday keys">
  <img src="Docs/Images/victory.webp" width="32%" alt="Morning report with the wake time, disarm speed, streak and snooze count">
</p>

</details>

<sub>Captured in iPhone Simulator with the <a href="DETENTUITests/VisualAuditUITests.swift">visual test suite</a> and sample alarm data. The gallery uses full-resolution WebP copies. <a href="https://github.com/shahrdazri-ctrl/Detent-Alarm-clock/actions/runs/50333536405">View the capture run</a>.</sub>

## Build and run

Requires macOS, **Xcode 26.1+**, an **iOS 26.1+** simulator or iPhone, and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The app uses Swift 6 and Apple frameworks with no third-party runtime packages.

```sh
git clone https://github.com/shahrdazri-ctrl/Detent-Alarm-clock.git
cd Detent-Alarm-clock
brew install xcodegen
./Scripts/audit_codebase.sh
xcodegen generate
open DETENT.xcodeproj
```

Choose the **DETENT** scheme and an iPhone simulator. Use **Product → Run** to explore the app or **Product → Test** to run the unit, StoreKit, and UI suites. The project file is generated from [project.yml](project.yml).

For device testing, configure signing, App Groups, and CloudKit using the [release checklist](Docs/RELEASE_CHECKLIST.md). Before relying on an alarm, run **Settings → Test Real Alarm in 10 Seconds** on a signed iPhone. Verify Lock Screen behavior, audio, and haptics there.

<details>
<summary><strong>Source map and visual checks</strong></summary>

| Directory | Contents |
| --- | --- |
| [Design system](DETENT/DesignSystem) | SwiftUI controls, seven-segment digits, landscape drawing, and Metal shaders |
| [Features](DETENT/Features) | Console, onboarding, disarm modes, mixer, dock, and wake history |
| [Services](DETENT/Services) | AlarmKit, procedural audio, Core Haptics, and StoreKit 2 |
| [Shared](Shared) · [Widgets](DetentWidgetExtension) | Schedule calculations, App Group snapshots, widgets, Live Activities, and Control Center |
| [Unit tests](DETENTTests) · [UI tests](DETENTUITests) | Schedule, gesture, purchase, navigation, and screenshot coverage |

The [iOS workflow](.github/workflows/ios-ci.yml) builds both targets, runs the tests, and exports 14 simulator captures and six App Store slides. Download the `detent-ci-results-<run number>` artifact from a successful run to inspect the PNGs and Xcode result bundles.

[Build ledger](BUILD_LEDGER.md) · [Release checklist](Docs/RELEASE_CHECKLIST.md) · [Store metadata](AppStore/METADATA.md)

</details>
