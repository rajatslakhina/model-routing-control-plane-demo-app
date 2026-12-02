# RoutingPlane Demo

**The same iOS binary, before and after a model retirement.** This app replays Anthropic's 30 November 2026 API changes (Claude Sonnet 4.5 retired, fast mode removed from Claude Opus 4.8) against an app that shipped in October. With model IDs compiled in, 0 of 2 features work. Routing through [RoutingPlane](https://github.com/rajatslakhina/model-routing-control-plane-kit), the same build serves 6 of 6 requests with no App Store release.

[![CI](https://github.com/rajatslakhina/model-routing-control-plane-demo-app/actions/workflows/ci.yml/badge.svg)](https://github.com/rajatslakhina/model-routing-control-plane-demo-app/actions/workflows/ci.yml)

| 30 Nov replay | Signed table | Session pinning |
|---|---|---|
| <img src="Demo/Screenshots/replay.png" width="260" alt="Replay screen: control plane serves 6 of 6 requests while hard-coded model IDs serve 0 of 2"> | <img src="Demo/Screenshots/table.png" width="260" alt="Signed table screen: v2 accepted, a tampered v3 and a replayed v1 rejected"> | <img src="Demo/Screenshots/pinning.png" width="260" alt="Pinning screen: conversation A keeps claude-sonnet-5-5 after the primary changes, and moves only when it is removed"> |

Screenshots from an iOS 27.2 Simulator (iPhone 17 Pro), captured headlessly with `simctl` from the build that resolved the library's v2.0.7 tag from GitHub.

## Why this matters

A server can be redeployed the day a model is retired. An app binary can't: users update on their own schedule. So any model ID or request parameter compiled into the app is a production dependency you can't patch. This demo shows the alternative working end to end: features ask for a capability tier, and a signed routing table that the server can change decides which model serves it.

## What each screen shows

**30 Nov replay.** The app's compiled-in routing table still names `claude-sonnet-4-5` and Opus fast mode. The simulated API now answers 404 for Sonnet 4.5 and 400 for `speed: fast`.
- *Hard-coded:* both features fail on every request.
- *Control plane, same table:* Sonnet 4.5 is retired after one 404 and never called again; Haiku serves. The fast-mode binding is quarantined after two requests that it rejected and plain Opus then served; after that it's skipped.

**Signed table.** The simulated routing service publishes v2, which the app verifies (Ed25519) and adopts. A v3 with one byte changed in transit is rejected (`badSignature`). A validly signed v1 replayed by an attacker or a stale cache is rejected because versions only go up. The v2 plan also shows on-device rollout rules: a 10% canary this install falls outside (bucket 68), and a binding that needs app 1.6 (this build is 1.4.0).

**Session pinning.** Conversation A starts on `claude-sonnet-5-5`. Table v3 promotes `claude-haiku-5-5`. A stays on Sonnet, keeping its prompt cache, while new conversation B gets Haiku. Table v4 removes Sonnet, and only then does A move.

## How the demo is put together

- `Demo/DemoApp.swift` owns the app's **baked-in routing table** (the October table) and passes it, with the app version and install ID, to `RoutingPlaneDemoView` from the library's `RoutingPlaneUI` product.
- The model API and the routing service are **simulated in-process** and deterministic, so every run shows the same thing. The error shapes match what the library's default classifier expects; they are not captured API responses.
- `Demo.xcodeproj` depends on the library as a **remote Swift package** (`XCRemoteSwiftPackageReference`), pinned *up to next major* from the library's release tag. Nothing is vendored or path-linked.
- The install ID is fixed (`demo-install-0002`) so the rollout screen is reproducible. A real app generates a random one once and stores it.

## Decisions and limits

- **The screens live in the library, in its separate `RoutingPlaneUI` product, not in this repo.** So this repo is small: one Swift file that owns the baked-in table and the launch arguments. *Rejected:* copying the views into the app, which would let the demo drift from the library it claims to show. *Trade-off:* little code of your own to read here, but every pixel comes from the pinned library tag, and the core `RoutingPlane` module stays free of SwiftUI.
- **Simulated, not live.** The model API and the routing service run in-process with a fresh signing key per run, so the demo needs no API key and gives the same result every time. It shows the routing decisions, not real latency or real error payloads.
- **No disk cache configured.** The demo passes no `persistence`, so the "cache" table source and its re-verification on launch are covered by the library's tests, not shown here.
- **Each tab builds its own router.** Health state (retired models, quarantine, pins) doesn't carry between tabs; each screen is a self-contained scenario.
- **Fixed install ID** (`demo-install-0002`), so the rollout buckets are reproducible.
- **CI builds the app but doesn't launch it.** The launch evidence is the Simulator run described under Verification.

## How to run it

1. `git clone https://github.com/rajatslakhina/model-routing-control-plane-demo-app.git`
2. Open `Demo.xcodeproj` in Xcode 16 or later. Xcode resolves the RoutingPlane package from GitHub.
3. Select the **Demo** scheme and an iOS 17+ Simulator, then Build & Run.

Each tab runs its scenario the first time it appears; **Run again** repeats it. To open a specific tab, pass `-screen replay`, `-screen table` or `-screen pinning` as a launch argument.

## Verification

- **Ran on a Simulator:** built with `xcodebuild` against the library's v2.0.7 tag, resolved from GitHub with a clean derived-data folder, installed on a freshly created iPhone 17 Pro (iOS 27.2) simulator, and launched once per screen with `-screen`. The process was still alive 9 seconds after each launch, and the screenshots above are from those launches.
- **CI** (see the [Actions tab](https://github.com/rajatslakhina/model-routing-control-plane-demo-app/actions)) runs on GitHub's `macos-15` runner. It resolves the package from GitHub with `xcodebuild -resolvePackageDependencies`, then builds the app for `generic/platform=iOS Simulator`. CI builds the app; it does not launch it.
- The library's own tests (XCTest, including the 30 Nov replay as a unit test) run in the [library repo's CI](https://github.com/rajatslakhina/model-routing-control-plane-kit/actions).

## License

MIT
