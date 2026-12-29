---
name: XCUITest System Integrations
description: Authoring and debugging XCUIAutomation (XCUITest) UI tests that interact with built-in system integrations — TCC permission prompts, HealthKit authorization sheets, push and local notification banners, Settings and SpringBoard navigation, sign-in sheets. Use when writing UI tests that need system-app bundle identifiers, handle system alerts, or test HealthKit or notification integrations.
disable-model-invocation: true
metadata:
  opencode/autoinvoke: false
---

# XCUITest System Integrations

Reference for driving built-in iOS system UI from UI tests: which process hosts each surface, what bundle identifier to query, and how to set or reset the state that gates it.

Provenance: `[apple-docs]` Apple documentation/release notes/WWDC/Apple Support · `[community]` third-party reports, verify on your runtime · `[ground-truth]` measured Dec 2026 on Xcode 27.3 (27C47), iPhone Duo simulator, iOS 27.2 runtime.

> **Version drift.** This project deploys to iOS 18; `[ground-truth]`/`[community]` items were measured on iOS 26.5–27.2 simulators. Prefer predicate-based queries over exact element types and index paths.

---

## 1. Framework naming and imports

| Term | Status |
|------|--------|
| `XCUIAutomation` | **Official** framework name. Standalone since Xcode 16.3; `import XCTest` re-exports it `[apple-docs]` |
| `XCUITest` | Informal / community name for UI testing with XCUIAutomation |
| Documented import | `import XCUIAutomation` (`import XCTest` still compiles for legacy XCTestCase tests) |

Swift Testing UI tests (`[apple-docs]`, Xcode 27.3 release note `95593221` — *"Xcode now supports writing UI tests with Swift Testing and XCUIAutomation"*):

```swift
import Testing
import XCUIAutomation

@MainActor
@Suite
struct OnboardingUITests {
    let app = XCUIApplication()

    init() {
        app.launchArguments += ["-mockOnboarding"]
        app.launch()
    }

    @Test
    func landsOnWelcome() {
        #expect(app.staticTexts["Welcome"].waitForExistence(timeout: 5))
    }
}
```

Constraints that bite:

- **`@MainActor` required** — most of XCUIAutomation is main-actor isolated `[apple-docs]`.
- **No `deinit` in structs** — setup in `init()` (Apple's documented shape), teardown inline `[apple-docs]`.
- **No `continueAfterFailure`** — use `try #require(...)` for fatal preconditions `[apple-docs]`.
- **No async UI waits** — `waitForExistence(timeout:)`, `wait(for:timeout:)` are synchronous; never `await` them. (The `await` in the repo's sheet driver is on `XCTNSPredicateExpectation`, XCTest's async API.)
- **UI tests already run serially** `[apple-docs]`. Do **not** write `@Test(.serialized)` on a plain test: `.serialized` is a suite/parameterized trait with no effect there (a diagnostic is emitted). Use `@Suite(.serialized)` if you want it explicit.
- **XCTest-only APIs** (unavailable in `@Test`): `addUIInterruptionMonitor`, `XCTContext.runActivity`.
- `[community]` Xcode 27.2+: one report of a default build setting blocking `import Testing` in a UI test target; XCTest activity records but not Swift Testing ones appearing in result bundles; no automatic failure screenshot for a failed Swift Testing UI test (Xcode 27.3, see §11).

---

## 2. XCUIApplication initializers and lifecycle

| Call | Behavior `[apple-docs]` |
|------|-------------------------|
| `XCUIApplication()` | Proxy for the scheme's Target Application |
| `XCUIApplication(bundleIdentifier:)` | For iOS/tvOS: the system installs the matching app build and launches it. If no matching build is found, it launches the existing installed app for that bundle ID. Use this to **query** system apps and view services |
| `.launch()` | Synchronous. Terminates a running instance, cold-launches. Failure halts the test |
| `.activate()` | Synchronous. Foregrounds without terminating; auto-launches if not running; **re-supplies the original `launch()` args/env**. Failure halts the test |
| `.launchArguments` / `.launchEnvironment` | Settable on any proxy, but only meaningful for an app **that proxy launches**. Defaults are the args/env Xcode passes. Useless/unsupported on system apps and view services |
| `.state`, `.terminate()`, `.wait(for:timeout:)` | State / teardown helpers |
| `XCUIApplication.open(_ url:)` / `XCUISystem.open(_ url:)` | Open a URL in the app / in the default handler app |
| `.resetAuthorizationStatus(for:)` | See §5 |

- **Never `launch()` a view service or SpringBoard.** Apple's initializer installs/launches a matching *app build*; a view service has none. Query view services as proxies while their sheet is on screen; `springboard.activate()` is fine to go Home.
- `XCUIApplication` is a proxy to **one** app — not to SpringBoard. Hold several proxies in one test (app under test, SpringBoard, sheet host).
- `XCUIDevice.shared.press(.home)` and `springboard.activate()` both background the app under test.
- `app.activate()` restores the original `launch()` args/env; `springboard.activate()` says nothing about your app.

---

## 3. System bundle ID catalog

Bundle IDs are **case-sensitive** `[apple-docs]`. Canonical source: Apple Platform Deployment
[Bundle IDs for native iPhone and iPad apps](https://support.apple.com/guide/deployment/bundle-ids-for-iphone-and-ipad-apple-apps-depece748c41/web)
(linked from Apple's `init(bundleIdentifier:)` doc; old `/documentation/xctest/...` URLs 404 — docs moved under `/documentation/xcuiautomation/`).

### Core system apps `[apple-docs]`

| App | Bundle ID | UI-test use case |
|-----|-----------|------------------|
| Settings | `com.apple.Preferences` | Per-app permission toggles, notification settings, Health > Data Access & Devices |
| SpringBoard | `com.apple.springboard` | TCC alerts, notification banners, Home screen, app switcher, Apple ID alert |
| Health | `com.apple.Health` | Verify written data (**capital H**) |
| Safari | `com.apple.mobilesafari` | Web links opened in Safari |
| Messages | `com.apple.MobileSMS` | Deep-link / shared-content tests |
| Photos | `com.apple.mobileslideshow` | Library verification |
| Calendar | `com.apple.mobilecal` | Event handoff |
| Maps | `com.apple.Maps` | Directions handoff |
| Contacts | `com.apple.MobileAddressBook` | Contact picker verification |
| Files | `com.apple.DocumentsApp` | Document picker / file handoff |
| Wallet | `com.apple.Passbook` | Wallet passes (not Passwords) |
| Passwords | `com.apple.Passwords` | Password app (iOS 18+); distinct from `Passbook` |
| Shortcuts | `com.apple.shortcuts` | Shortcut execution handoff |
| News | `com.apple.news` | |
| Reminders | `com.apple.reminders` | |
| Siri | `com.apple.siri` (service), `com.apple.SiriApp` (app) | Both in the iOS 27.2 runtime `[ground-truth]` |
| Fitness | `com.apple.Fitness` | Activity ring verification |

### Additional stock apps (20 gaps) `[apple-docs]` via Apple Support table

| App | Bundle ID | App | Bundle ID |
|-----|-----------|-----|-----------|
| Camera | `com.apple.camera` | Notes | `com.apple.mobilenotes` |
| Music | `com.apple.Music` | Calculator | `com.apple.calculator` |
| Podcasts | `com.apple.podcasts` | FaceTime (iOS) | `com.apple.facetime` |
| Clock | `com.apple.mobiletimer` | App Store | `com.apple.AppStore` |
| Tips | `com.apple.tips` | Phone | `com.apple.mobilephone` |
| Translate | `com.apple.Translate` | Mail | `com.apple.mobilemail` |
| Voice Memos | `com.apple.VoiceMemos` | Books | `com.apple.iBooks` |
| Weather | `com.apple.weather` | Freeform | `com.apple.freeform` |
| Home | `com.apple.Home` | Games (Apple Games, iOS 26+) | `com.apple.games` |
| Stocks | `com.apple.stocks` | Apple TV | `com.apple.tv` |

Also in the Apple Support table: `com.apple.findmy` (Find My), `com.apple.MobileStore` (iTunes Store), `com.apple.Bridge` (Watch), `com.apple.rsvp` (Invites), `com.apple.sports` (Apple Sports), `com.apple.journal` (Journal), `com.apple.measure` (Measure), `com.apple.compass` (Compass), `com.apple.Magnifier`, `com.apple.Numbers`, `com.apple.Pages`, `com.apple.Keynote`, `com.apple.Preview` (App Store app since Jun 2025; not guaranteed in stock runtimes). `com.apple.videos` is the legacy Videos app.

> **Availability varies.** `[ground-truth]` `simctl listapps booted` on the iPhone Duo / iOS 27.2 runtime registered 39 apps and had **no** Camera, Music, Podcasts, Clock, Phone, Mail, Notes or Calculator — they exist in the runtime image but are lazy-staged. Verify per runtime with §10.

### View services and system-UI hosts

These present sheets/alerts over your app. **Do not `launch()` them** — create the proxy after the host action, query while the sheet is visible. `[ground-truth]` all of the below except `AuthorizationPromptService`-on-iOS notes exist on disk in the iOS 27.2 runtime under `HealthPrivacyService.app`, `AuthorizationPromptService.app`, `LocalAuthenticationUIService.app`, `AuthenticationServicesUI.app`, `AuthKitUIService.app`, `SharingViewService.app`, `SafariViewService.app`, `LimitedAccessPromptView.app` — none appear in `listapps`.

| Bundle ID | Hosts | Caveats |
|-----------|-------|---------|
| `com.apple.springboard` | Home screen, app switcher, **TCC prompts**, notification banners | The XCUITest-facing host for TCC alerts `[apple-docs]`. iOS 27.2: allow button nested twice → `.firstMatch`; deny uses U+2019 `[community]` |
| `com.apple.HealthPrivacyService` | **HealthKit authorization sheet** ("Health Access") | §6. iOS 18 entitlements include `com.apple.UIKit.vends-view-services` `[community]` |
| `com.apple.tcc.AuthorizationPromptService` | Internal; added iOS 27.0 | The **macOS** TCC GUI. On iOS 27.2 sims mic/ATT prompts still resolve through `com.apple.springboard` `[community]`. Do not target it |
| `com.apple.LocalAuthenticationUIService` | Face ID / Touch ID HUD, device-passcode sheet from `LAContext.evaluatePolicy` | No supported passcode-automation API. iOS 27: buttons 0–9 / Delete / Cancel + `Passcode` field; older: `secureTextFields["Passcode"]`; iOS 27 screenshots redact the keypad while AX exposes it `[community]`. Legacy sibling `com.apple.CoreAuthUI` |
| `com.apple.AuthenticationServicesUI` | Passkey / FIDO sign-in (`fido://`), webcredentials sheets | iOS 26+: Sign in with Apple sheet reported **not exposed** to the AX tree (Appium #21844) `[community]`. Verify live |
| `com.apple.AuthKitUIService` | Apple Account / iCloud sign-in sheet, SIWA account sheet | Same iOS 26 accessibility caveat `[community]`. Sheet host only |
| `com.apple.SafariViewService` | `SFSafariViewController` + browser leg of `ASWebAuthenticationSession` | iOS 26+: own app container — web content leaves your app's hierarchy `[community]` (WebKit PR #2970, Maestro PR #2872). Some flows `activate()` then tap `buttons["Done"]` |
| `com.apple.SharingViewService` | AirDrop / proximity-sharing (NameDrop) UI only | **Not** the in-app share sheet — `UIActivityViewController` renders in your own process (§9) |
| `com.apple.ContactsUI.LimitedAccessPromptView` | Contacts limited-access prompt ("How do you want to share contacts?") | iOS 18+ `[community]`. One iOS 27 sim report: prompt and limited picker invisible to XCUITest → coordinate taps needed (cabal-infra #872) |

### Capitalization traps (guess → reality) `[apple-docs]`

| Guess | Reality | Guess | Reality |
|-------|---------|-------|---------|
| `com.apple.health` | `com.apple.Health` | `com.apple.Calendar` | `com.apple.mobilecal` |
| `com.apple.Games` / `.GameCenter` | `com.apple.games` | `com.apple.Safari` | `com.apple.mobilesafari` |
| `com.apple.TV` / `.videos` | `com.apple.tv` | `com.apple.clock` | `com.apple.mobiletimer` |
| `com.apple.FaceTime` (macOS) | `com.apple.facetime` on iOS | `com.apple.FreeForm` | `com.apple.freeform` |
| `com.apple.Messages` | `com.apple.MobileSMS` | `com.apple.FindMy` | `com.apple.findmy` |
| `com.apple.Wallet` | `com.apple.Passbook` | `com.apple.AppleStore` | `com.apple.AppStore` |
| `com.apple.Photos` | `com.apple.mobileslideshow` | `com.apple.iTunesStore` | `com.apple.MobileStore` |
| `com.apple.Contacts` | `com.apple.MobileAddressBook` | `com.apple.preview` (Intune conflict) | `com.apple.Preview` — trust Apple Support |
| `com.apple.Files` | `com.apple.DocumentsApp` | `com.apple.maps` | `com.apple.Maps` |
| `com.apple.Settings` / `.preferences` | `com.apple.Preferences` | Wallet vs Passwords | `com.apple.Passbook` ≠ `com.apple.Passwords` |

Lowercase-first-word family: `weather`, `stocks`, `tips`, `podcasts`, `reminders`, `shortcuts`, `news`, `journal`, `calculator`, `camera`, `compass`, `measure`, plus the whole `mobile*` family (`mobilemail`, `mobilenotes`, `mobilephone`, `mobiletimer`, `mobilecal`, `mobileslideshow`, `mobilesafari`, `mobilegarageband`).
Capitalized: `Home`, `Health`, `Fitness`, `Music`, `Translate`, `VoiceMemos`, `Maps`, `Passwords`, `Magnifier`, `Bridge`, `Preview`, `Numbers`, `Pages`, `Keynote`. SpringBoard is all lowercase; `HealthPrivacyService` capital H, P, S; `SafariViewService` capital S, V, S.

---

## 4. TCC permission prompts (camera, mic, photos, location, notifications, ATT, ...)

`[apple-docs]` WWDC20 10220: *"these alerts do not originate from your app but from the system."* From XCUITest they live under the **SpringBoard** proxy — not the app under test, not `com.apple.tcc.AuthorizationPromptService` (internal/macOS TCC GUI; iOS role undocumented).

```swift
let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
let allow = springboard.alerts.firstMatch.buttons
    .matching(NSPredicate(format: "label == 'Allow' OR label == 'Allow While Using App'"))
    .firstMatch
XCTAssertTrue(allow.waitForExistence(timeout: 5))
allow.tap()
```

- **`.firstMatch` always.** `[community]` patrol PR #3551 (merged Dec 21 2026, iOS 27.2): allow control nested twice → `buttons["Allow"]` ambiguous. Notification-permission alert was **not** affected.
- **"Don't Allow" uses U+2019** (`Don\u{2019}t Allow`), not ASCII `'` `[community]`.
- Prompt identifiers can be internal service names: `[community]` patrol #3340 (iOS 27.2) saw the mic alert as `Alert 'kTCCServiceMicrophone-alert'` / `Button 'kTCCServiceMicrophone-allow-button'` under `com.apple.springboard`. Predicate on `label` + `.firstMatch`; don't hard-code them.
- `addUIInterruptionMonitor`: not marked deprecated `[apple-docs]`, but Apple's contract is **unexpected** blocking UI only — not expected alerts. `[community]` unreliable for SpringBoard alerts since iOS 17 (flutter/packages #5176, Apple forum 737880; MobileBoost Aug 2026 cites Apple-engineer confirmation). It is an `XCTestCase` instance method → XCTest-only.

---

## 5. Permission setup and reset

Host side — `xcrun simctl privacy` (Xcode 27.3, verbatim) `[ground-truth]`:

```sh
xcrun simctl privacy booted grant  <service> <bundle-id>
xcrun simctl privacy booted revoke <service> <bundle-id>
xcrun simctl privacy booted reset  <service> [<bundle-id>]   # bundle id optional for reset
```

Services: `all`, `calendar`, `contacts-limited`, `contacts`, `location`, `location-always`, `photos-add`, `photos`, `media-library`, `microphone`, `motion`, `reminders`, `siri`.
**No `health`, no `notifications`, no `camera`** (`[ground-truth]`; `grant notifications` → "Operation not permitted" `[community]`). Apple warns bypassing Info.plist usage-description requirements can mask bugs.

In test — `resetAuthorizationStatus(for:)` (`[apple-docs]` WWDC20 10220, iOS 14+ / Xcode 12):

```swift
let app = XCUIApplication()
app.resetAuthorizationStatus(for: .health)   // XCUIProtectedResource
app.launch()
```

- *"Makes your app behave as if it had never asked"*; `XCUIProtectedResource` includes `.health`, `.photos`, `.camera`, `.microphone`, and more.
- Call **before** `launch()`; it may terminate the running app.
- Works for Health, unlike `simctl privacy`. Whether it reliably re-presents the Health sheet on iOS 26/27 sims is **unverified** — measure it; cheaper than uninstall.

Host side — heavier resets:

| Action | When | Notes |
|--------|------|-------|
| `xcrun simctl uninstall <device> <bundle-id>` | Reset HealthKit grants | `[community]` + QA1906: simulator-proven (repo's `ui-test-coverage-report.sh` relies on it). Physical device mixed — one report says grants persist across reinstall |
| `xcrun simctl erase <device>` | Last resort | Wipes everything; shut the device down first |
| `applesimutils --setPermissions notifications=YES` | Notifications only | `[community]` edits `VersionedSectionInfo.plist` + restarts SpringBoard |

Scheme **Test pre-actions** (Run Script) are the natural home for host-side resets — they run on the Mac before the test action starts (§11).

---

## 6. HealthKit authorization sheet

Host: **`com.apple.HealthPrivacyService`** ("Health Access") `[ground-truth]` (XCTApps; iOS 18 entitlements `com.apple.UIKit.vends-view-services` `[community]`). Vend view service — **do not `launch()`**; create the proxy after your app calls `requestAuthorization(toShare:read:)`.

Presentation semantics `[apple-docs]`:

- Sheet appears when **at least one requested type is undecided** — `getRequestStatusForAuthorization(toShare:read:) == .shouldRequest`. Not "only while `.notDetermined`" globally: newly requested undecided types re-present; already-decided types complete without prompting.
- `authorizationStatus(for:)` is **share/write-only**.
- `requestAuthorization` calls its completion with success after the user finishes regardless of grant/deny.

Flow drift:

- iOS 26/27: **two pages** — topic list ("Select All N Topics") → data-range page (Allow disabled until a range row is picked) `[community]`.
- iOS 27.0: `Allow` may render as **StaticText** not Button `[community]` (onigiri). Nav-bar id `HealthUI.HKAuthorizationTimeBoundedView`; stable ids `UIA.Health.*`; iOS 27.2 shows "Select All 5 Topics" `[ground-truth]`.
- Keep selectors predicate-based (`label == 'Allow' OR label == 'Continue'`), never index-based.

Working pattern, adapted from `test-springboard/RickyRunsProject/RickyRunsUITests/OnboardingE2ETests.swift`:

```swift
import XCTest

@MainActor
final class OnboardingE2ETests: XCTestCase {
    private static let healthPrivacyServiceBundleID = "com.apple.HealthPrivacyService"
    private var app: XCUIApplication!

    override func setUp() async throws {
        app = XCUIApplication()
        // Mock launch args bypass onboarding/notifications so the sheet is reached deterministically.
        app.launchArguments.append("-mockOnboarding")
        app.launchArguments.append("-mockAppDidFinishLaunchProcessor")
        app.launchArguments.append("-mockUserNotificationService")
        app.launch()
        XCUIDevice.shared.orientation = .portrait
    }

    func test_completeFlow() async throws {
        app.buttons["Access Health Data"].tap()

        let healthAccess = XCUIApplication(bundleIdentifier: Self.healthPrivacyServiceBundleID)
        let selectAll = healthAccess.staticTexts["Select All 5 Topics"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: 10))
        selectAll.tap()

        // Page 1 confirm row starts below the fold; label differs by presentation.
        let confirm = healthAccess.staticTexts.matching(
            NSPredicate(format: "label == 'Allow' OR label == 'Continue'")
        ).firstMatch
        try tapWhenHittable(confirm, in: healthAccess)

        // Page 2: pick a hittable range row before Allow enables.
        let allRow = healthAccess.staticTexts["All Recorded Data and Future Data"]
        let pastRow = healthAccess.staticTexts["Past 30 Days and Future Data"]
        _ = allRow.waitForExistence(timeout: 10) || pastRow.waitForExistence(timeout: 10)
        let rangeRow = [allRow, pastRow].first { $0.exists && $0.isHittable } ?? allRow
        try tapWhenHittable(rangeRow, in: healthAccess)

        let allow = healthAccess.buttons["Allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 10))
        let enabled = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "enabled == true"), object: allow)
        await fulfillment(of: [enabled], timeout: 5)
        allow.tap()
    }

    private func tapWhenHittable(
        _ element: XCUIElement, in sheet: XCUIApplication, timeout: TimeInterval = 10
    ) throws {
        XCTAssertTrue(element.waitForExistence(timeout: timeout))
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(timeout))
        while !element.isHittable, clock.now < deadline { sheet.swipeUp() }
        XCTAssertTrue(element.isHittable, "\(element.label) should be hittable")
        element.tap()
    }
}
```

Three reusable ideas: the **`tapWhenHittable` scroll loop**, the **`XCTNSPredicateExpectation` on `enabled == true` before tapping Allow**, and **mock launch args**.

Reset ladder (in order): (1) `resetAuthorizationStatus(for: .health)` before `launch()` — documented, iOS 27 sim behavior unverified; (2) `xcrun simctl uninstall <device> <bundle-id>` — simulator-proven; (3) `xcrun simctl erase <device>`. No `simctl privacy` health service exists `[ground-truth]`.

---

## 7. Notification testing

### Remote push — host side only

The UI test runner executes **inside the simulator** and cannot run `xcrun simctl`. Trigger pushes from the Mac: a CI step, a scheme **Test pre-action** script (runs before the test action — not mid-test), or a host service the test signals.

```sh
xcrun simctl push <device> [<bundle-id>] <payload.json | ->
```

`xcrun simctl help push` (Xcode 27.3, verbatim) `[ground-truth]`: payload must be a JSON object with an `aps` dict of valid APNS values, **≤ 4096 bytes**; `<bundle-id>` optional if the payload has a top-level `"Simulator Target Bundle"` key (argument overrides file value); **only application remote push** — VoIP, Complication, FileProvider unsupported. `[community]` Xcode 11.4 known issue: Notification Service Extensions don't run for simulated pushes (`mutable-content` not honored); unverified for Xcode 27.

```json
{ "Simulator Target Bundle": "com.example.RickyRuns",
  "aps": { "alert": { "title": "Run complete", "body": "5 km logged" }, "sound": "default" } }
```

Prerequisites:

- **Notification authorization already granted**, else delivery fails with `UNErrorDomain` 2003 *"Source is not authorized"* `[community]` (auto-mobile #8175, iOS 27.0/27.1). `simctl privacy` cannot grant it — use `applesimutils --setPermissions notifications=YES` or an in-test tap on the SpringBoard alert.
- **App backgrounded** for a banner: `XCUIDevice.shared.press(.home)` or `springboard.activate()` — unless foreground `willPresent` returns `.banner`.
- Banners **auto-dismiss** — use `waitForExistence(timeout:)` with a realistic window; clear stale notifications between tests and watch scheduling races (`[community]` debugotter: 3s local notification fired while foreground).

### Banner query (SpringBoard proxy)

Accessibility shape `[community]`: private element type `BannerNotification` (raw 83), identifier `NotificationShortLookView`, label `"<AppName>, now, <Title>, <Body>"`.

```swift
let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
let banner = springboard.descendants(matching: .any)["NotificationShortLookView"]
XCTAssertTrue(banner.waitForExistence(timeout: 10))
banner.tap()   // delivers the tap to the app's notification delegate
```

iOS 14–18 pattern: `springboard.otherElements["Notification"].descendants(matching: .any)["NotificationShortLookView"]`. iOS 26.5+ moved banners **outside** `otherElements["Notification"]` — the flat query above is the robust one (`[community]` stream-chat-swift PR #4470, merged Dec 10 2026); predicate on `label` as fallback.

### Local notifications

- No `simctl` command exists `[apple-docs]`. Schedule from inside the app with `UNUserNotificationCenter.add(_:)` + `UNTimeIntervalNotificationTrigger`, triggered by a launch argument.
- Same SpringBoard banner path; tapping invokes the same `UNUserNotificationCenterDelegate.userNotificationCenter(_:didReceive:)` as remote push `[community]` (pixeldock 2017, SO 42537678, debugotter iOS 26.5 Oct 2026).
- `[community]` bonus: the async delegate variant crashed on tap in one app — use the completion-handler form if hit.

---

## 8. Settings app (`com.apple.Preferences`)

```swift
let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
settings.launch()      // fresh instance; leaves your app's own state alone
settings.activate()    // foreground if already running
```

- Per-app permission toggles, Notifications settings, Health > Data Access & Devices, Battery.
- **Paths shift across iOS versions** ("Privacy & Security" vs "Apps" groups; Health > Data Access) — label queries are **version-sensitive**; navigate from the root each time.
- Return to your app with `app.activate()`.

---

## 9. Other system UI

| Surface | Process | Test approach |
|---------|---------|---------------|
| Face ID / Touch ID HUD, passcode sheet | `com.apple.LocalAuthenticationUIService` | Query as proxy after `LAContext.evaluatePolicy`. No supported passcode-automation API. iOS 27: buttons 0–9 / Delete / Cancel + `Passcode` field; older: `secureTextFields["Passcode"]`; iOS 27 screenshots redact keypad, AX present `[community]` |
| Share sheet (`UIActivityViewController`) | **Your app's own process** | Query your app proxy: `otherElements["ActivityListView"]`, `buttons["Close"]`. System activities localized; third-party appear as `"Activity"` `[community]`. Not `com.apple.SharingViewService` (AirDrop only) |
| `SFSafariViewController` / `ASWebAuthenticationSession` | `com.apple.SafariViewService` | Do not `launch()`. iOS 26+: own container — query `XCUIApplication(bundleIdentifier: "com.apple.SafariViewService")`, not the host app `[community]`. Some flows `activate()` then tap `buttons["Done"]` |
| Sign in with Apple / Apple Account sheet | `com.apple.AuthenticationServicesUI` / `com.apple.AuthKitUIService` | `[community]` accessibility exposure reported broken on iOS 26+ (Appium #21844). Intercept/inject auth or skip real SIWA in UI tests |
| Contacts limited-access prompt | `com.apple.ContactsUI.LimitedAccessPromptView` | iOS 18+ `[community]`. One iOS 27 sim report: invisible to XCUITest → coordinate taps (cabal-infra #872) |
| Rotation | — | `XCUIDevice.shared.orientation = .portrait` |

**iPhone Duo folding** `[apple-docs]`: Xcode 27.3 adds **`XCUIHinge`** (XCUIAutomation) for setting the hinge angle (verify the exact signature in the 27.3 release notes / XCUIAutomation docs). The repo note's `xcrun devicectl device appResize --fold-state` is **not** in Apple's `devicectl` docs and is likely fabricated — do not use it.

---

## 10. Discovery: finding bundle IDs on your runtime

```sh
# A. Registered apps (OpenStep plist, not JSON) — user-visible apps only
xcrun simctl listapps booted \
  | plutil -convert json -o - -- - \
  | jq -r 'to_entries[] | "\(.key)\t\(.value.ApplicationType)\t\(.value.CFBundleDisplayName)"'

# B. Existence probe — resolves hidden view services; needs a booted device
xcrun simctl get_app_container booted <bundle-id> app

# C. Runtime roots for installed iOS runtimes
xcrun simctl list runtimes -j \
  | jq -r '.runtimes[] | select(.platform=="iOS") | "\(.name)\t\(.runtimeRoot)"'
```

- **A** separates `System` vs `User`; hidden services (`HealthPrivacyService`, `SafariViewService`, `LocalAuthenticationUIService`, ...) **never appear**. **Lazy staging** is real: Camera/Music/Clock/Phone existed on disk but not in `listapps` `[ground-truth]`.
- **B** prints the `RuntimeRoot` path if present, `NSPOSIXErrorDomain code=2` if absent. `[ground-truth]` all view services in §3 resolved on disk despite never appearing in `listapps`.
- **C** + `plutil -extract CFBundleIdentifier raw <RuntimeRoot>/Applications/*.app/Info.plist`; unreadable/binary plists → retry `plutil -p`, else fall back to **B**. Mounted-runtime pattern:
  `/Library/Developer/CoreSimulator/Volumes/iOS_<build>/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS <ver>.simruntime/Contents/Resources/RuntimeRoot/Applications/<Name>.app/Info.plist` (e.g. `iOS_23F77` → 26.5, `iOS_22A3351` → 18.0, `iOS_23A343` → 26.0). Xcode-embedded legacy path under `/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS.simruntime/...`.
- Verify a hidden service is alive while its sheet shows: `xcrun simctl spawn booted launchctl list | grep -i <name>`, or inspect the owning process in Debug View Hierarchy (elements carry a different pid) `[community]`.
- Brand-new services (e.g. `AuthorizationPromptService`, iOS 27.0): Ravel (ravel.dbg.re) filesystem/entitlement diffs, blacktop/ipsw-diffs, codecolor.ist entitlement DB `[community]`.
- Host device info: `xcrun devicectl list devices`, `devicectl device info details <id>`, `--json-output`. Identifier ≠ UDID — the UDID is `deviceProperties.udid`; don't parse terminal text `[apple-docs]`.
- Prefer not fighting a prompt: pre-grant with `simctl privacy` (§5) or `resetAuthorizationStatus(for:)` before `launch()`.

---

## 11. Attachments, screenshots, test plans

```swift
// XCTest
let shot = XCUIScreen.main.screenshot()
let attachment = XCTAttachment(screenshot: shot)
attachment.name = "HealthKit sheet"
attachment.lifetime = .keepAlways
add(attachment)
```

Other XCTest initializers: `XCTAttachment(image:quality:)`, `contentsOfFileAtURL:`, `string:`, `plistObject:` `[apple-docs]`. Swift Testing: `Attachment.record(value, named:)` (Swift 6.2+ / Xcode 26+); image overload takes `as: .png`.

**Test plans** (`.xctestplan`) `[apple-docs]`: Automatic Screen Capture, Preferred Capture Format, Arguments Passed on Launch, Environment Variables, Simulated Location, Execution Order, Repetition, Timeouts, sanitizers, coverage, tags/suites/functions/parameterized cases (test plans **do** support Swift Testing). CLI: `xcodebuild -showTestPlans`, `-testPlan <name>`, `-only-test-configuration` / `-skip-test-configuration`, `-only-testing-tags` / `-skip-testing-tags` (Xcode 16.3).

**Scheme pre/post-actions** are a **scheme** feature, not a test plan: Run Script / notification / custom scripts on each action (`[apple-docs]` *Customizing the build schemes*; script actions get target build settings as env vars). Correct home for host-side `simctl uninstall` / `simctl privacy` / `simctl push` — pre-actions run **before** the test action, not mid-test.

**Export quirks** `[community]`: failed Swift Testing UI test on Xcode 27.3 exported no automatic failure screenshot; automatic UI test attachments came as `.mp4` screen recording + "App UI hierarchy" + "Debug description"; `xcresulttool get log --type console` printed no console log for UI tests.

---

## 12. Pitfalls and corrections

1. **TCC prompts are SpringBoard's** — not your app's, not `com.apple.tcc.AuthorizationPromptService`. Query `springboard.alerts`. (WWDC20 10220: prompts don't originate from your app.)
2. **`addUIInterruptionMonitor` is for unexpected blocking UI only** — unreliable for SpringBoard alerts since iOS 17; XCTest-only.
3. **`XCUIApplication` is a proxy to one app** — not to SpringBoard.
4. **`launchArguments`/`launchEnvironment`** are settable on any proxy but only effective for an app that proxy *launches*; useless on system apps/view services. `activate()` re-supplies the original `launch()` args.
5. **Never `launch()` a view service or SpringBoard** — query while on screen.
6. **`com.apple.Health`**, capital H — `com.apple.health` is wrong.
7. **HealthKit sheet is per-type undecided** — not "only while `.notDetermined`"; `authorizationStatus(for:)` is share/write-only; use `getRequestStatusForAuthorization` to predict presentation.
8. **HealthKit can be reset** — `resetAuthorizationStatus(for: .health)` in-test; host-side `simctl uninstall` or `simctl erase`. "Cannot be reset from the host" is wrong.
9. **iOS 27.2 TCC alerts**: allow button can be nested twice → use `.firstMatch`; "Don't Allow" uses U+2019.
10. **Banner query**: `springboard.otherElements["Notification"]` is fragile on iOS 26.5+ — use `springboard.descendants(matching: .any)["NotificationShortLookView"]` (label predicate fallback).
11. **The UI test runner cannot execute `simctl`** — trigger pushes/resets from the host (CI, scheme pre-action, host service).
12. **Push needs pre-granted notification authorization** (else `UNErrorDomain` 2003); `simctl privacy` has no `notifications` service; app must be backgrounded for a banner.
13. **No async UI-wait API** — `waitForExistence(timeout:)` and friends are synchronous; `await`ing them is a compile error.
14. **Xcode already runs UI tests serially** — `@Test(.serialized)` is a no-op on non-parameterized tests; use `@Suite(.serialized)`.
15. **Documented import is `import XCUIAutomation`**; `import XCTest` still works via re-export.
16. **Swift Testing structs have no `deinit`** — setup in `init()`, teardown inline; no `continueAfterFailure` → `try #require`.
17. **Test plans do support Swift Testing**; scheme pre/post-actions are a scheme feature, not a test plan.
18. **`xcrun devicectl ... --fold-state` is not an Apple-documented command** — don't use it; Xcode 27.3 adds `XCUIHinge`.
19. **`SFSafariViewController` on iOS 26+** runs in its own container — query `com.apple.SafariViewService`, not the host app.
20. **Share sheet is in-process** — query your own app proxy; `com.apple.SharingViewService` is AirDrop/proximity only.
21. **Sign in with Apple sheet** accessibility reported broken on iOS 26+ (Appium #21844) — don't rely on real SIWA in UI tests.
22. **Settings and Health Data Access paths are version-sensitive** — navigate from the root.
23. **`simctl listapps` lists only registered visible apps** — hidden view services never appear; runtime presence ≠ registration.
