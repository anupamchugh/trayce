# Repository Guidelines (Trayce)

Trayce is an iPhone app (iOS 27, MVP demo) that collects booking PDFs and screenshots, works out which copy of each flight leg is current, and plans airport security trays from a photo of what you packed, with a Live Activity and widgets. Bundles `com.alcor.trayce` and `com.alcor.trayce.widgets`, App Group `group.com.alcor.trayce`, version 0.1.0 (1). This repository is public (MIT): write no private paths, account IDs, tokens or personal data, and no real bookings, PNRs, names or boarding passes, into any file or commit message.

## Structure

- `project.yml` (XcodeGen) is the source of truth. `Trayce.xcodeproj` is git-ignored: run `xcodegen generate` before any `xcodebuild` and after editing `project.yml` or adding, moving or deleting a file. It gives schemes `Trayce`, `TrayceWidgets` and `TrayceCore`.
- `Packages/TrayceCore` is a local package (iOS and macOS 27) with the booking model, `SupersedeResolver`, the text and IATA BCBP parsers and `RuleTable` reading `Resources/rules-IN.json`; it holds the only tests. `Trayce/` is the SwiftUI app, `TrayceWidgets/` the widget and Live Activity extension, `Shared/` is compiled into both.
- The project sets `SWIFT_DEFAULT_ACTOR_ISOLATION: MainActor` and approachable concurrency for the app targets; the package does not.
- The design spec and plan are in `docs/superpowers/`.

## Build and test

- Core tests on the Mac, no simulator: `swift test --package-path Packages/TrayceCore`. Passing is Swift Testing's `Test run with N tests ... passed` line; quote N.
- App build: `xcodegen generate`, then `xcodebuild -project Trayce.xcodeproj -scheme Trayce -destination 'generic/platform=iOS Simulator' build`; passing is `** BUILD SUCCEEDED **`. The app has no test target. (unverified on 10 Nov 2026)
- Simulator runs lease a device through Simlock (`simlock instructions`). Launch arguments `-demoSample`, `-demoBag`, `-demoTab 0|1|2`, `-demoScreen <name>`, `-demoStop 0...3` (with `-demoScreen walk`) and `-demoAsk` load the synthetic trip and screens. The simulator cannot run the camera, boarding-barcode reading, LiDAR or Vision's neural models (pack check falls back to a contour split); say what still needs an iPhone.

## Product rules

- Code decides every fact: PNR, which copy is current, Wh, tray, allowed or not. The on-device model only reads layouts the pattern reader cannot and phrases answers; a model field that does not appear in the document text is rejected. Keep that check on any new model field.
- Tray rules come only from the dated, sourced `rules-IN.json` and are shown as advice with their source. Live traffic shows adsb.lol positions only (ODbL, credited in `CREDITS.md`); there is no flight-status source.
- Documents are read on the device; the only network call is adsb.lol. Sample tickets, names, PNRs and barcodes are synthetic and generated at runtime.

## Tasks

- No beads ledger: `bd --readonly where` here resolves to a home-level ledger that belongs to another app, so never file beads there for this repo.

## Commit and releases

- Conventional subjects: `feat(core): ...`, `fix: ...`, `docs: ...`.
- No fastlane, App Store record or metadata in the repo. Signing, archiving for upload, TestFlight or App Store work runs only after the owner approves that exact action. Before any upload, move the `-demo*` launch-argument handling in `Trayce/App/TrayceApp.swift` and `Trayce/Showcase/AskView.swift` inside `#if DEBUG`: it is reachable in Release, and the `hidden-feature-gate` source scan of `Trayce`, `Shared` and `TrayceWidgets` failed with 6 hits on 10 Nov 2026.
