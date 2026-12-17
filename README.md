# GaitSense — Lab C (iOS / SwiftUI)

**Research question:** How do terrain, walking speed and elevation relate to cadence, step length and step regularity?

GaitSense is an iOS walking-analysis prototype for iPhone and iPad. It combines Core Motion, Core Location, Core Motion pedometer/barometer, MapKit, HealthKit, SwiftData and Swift Charts. The initial implementation is intentionally a testable foundation: real sensor capture and persistence are present, while algorithmic gait events and terrain segmentation are explicitly labelled as research estimates requiring validation.

## Open in Xcode

1. Open `GaitSense.xcodeproj` in Xcode 15 or newer.
2. Select the `GaitSense` scheme and test on a physical iPhone; also verify the adaptive interface on an iPad simulator or device.
3. Set a unique Bundle Identifier and select your Apple development Team.
4. In Signing & Capabilities, select your own **Personal Team** or paid Apple Developer Team. The project does not hard-code a Team ID. HealthKit is enabled; iCloud/CloudKit is intentionally disabled for this development build. Sessions are stored locally with SwiftData.
5. Confirm the Info settings include Motion, Location and Health usage descriptions.
6. Build and run on a physical iPhone. HealthKit and motion sensor behavior should be verified on device; Simulator is not a substitute for real walking data.

## Current implementation

- Live session: device motion, pedometer, GPS route and relative barometric altitude.
- Gait analysis: cadence and average step length from step count/distance; exploratory acceleration peak intervals and coefficient of variation.
- Terrain: GPS/altitude segment slope classification with conservative distance and vertical-accuracy checks.
- Health: read-only queries for walking speed, step length, asymmetry and double-support percentage.
- Persistence: local SwiftData session history. CloudKit sync is not enabled in this build, avoiding an iCloud entitlement requirement during development.
- UI: adaptive five-tab dashboard, live recording, MapKit route explorer, session history, HealthKit samples and responsive charts.
- Appearance: six persistent colour palettes plus system-independent light/dark selection, inspired by the supplied WeatherLab2 theme system.
- Navigation: five consistent primary tabs; History, Health and Settings are grouped under More to avoid the iPhone overflow tab and nested navigation.
- Data management: delete a single saved recording from its report, or clear all local history with confirmation.
- GPS is optional for recording. Motion and pedometer capture can proceed without route permission; route and terrain analysis are only available when valid location/altitude samples exist.
- Terrain classification uses validated altitude samples and accumulated route distance. Missing altitude is shown as unavailable, not misreported as flat terrain.
- Layout adapts to iPhone/iPad widths and compact landscape height; maps retain route-centred zoom controls.

## Important scientific limitations

1. Acceleration-magnitude peaks are only candidate gait events. They are not verified left/right foot contacts. Phone placement and cadence can change the signal substantially.
2. Average step length = distance / steps is a session average, not a per-step measurement.
3. GPS altitude is noisy. The current terrain segmentation uses GPS altitude and accuracy filters; compare it with CMAltimeter and a known elevation reference before drawing conclusions.
4. `CMAltimeter` reports relative altitude change from the start of its measurement, not an absolute terrain elevation profile.
5. HealthKit read authorization is privacy-preserving; an empty result does not prove that the user denied access. The app must treat missing samples as unavailable.
6. HealthKit walking steadiness is not queried as a generic quantity sample because its representation is not equivalent to the four quantity metrics in this first implementation.
7. The app is a research/learning prototype, not a medical device or diagnostic system.

## Architecture

- `Views/`: SwiftUI presentation and navigation.
- `ViewModels/`: session state transitions and orchestration.
- `Services/`: Core Motion, Core Location, pedometer, altimeter and HealthKit adapters.
- `Analysis/`: pure gait statistics and terrain segmentation.
- `Models/`: transfer models and SwiftData session model.
- `Design/`: shared colors and reusable cards.

The View does not directly start sensor APIs. `SessionViewModel` orchestrates services, the analysis layer computes derived metrics, and SwiftData persists completed sessions.

## Checkpoints / phased plan

- [ ] **Phase 1:** project builds; motion + GPS capture; save and reload one session.
- [ ] **Phase 2:** improve GPS route quality, MapKit route rendering and altitude profile; validate altitude.
- [ ] **Phase 3:** verify HealthKit authorization and sample availability on the test iPhone.
- [ ] **Phase 4:** validate step detector against manually annotated recordings; tune filtering and refractory period.
- [ ] **Phase 5:** implement robust terrain segments, session comparisons, exports and CloudKit sync.
- [ ] **Phase 6:** run repeated flat/uphill/downhill experiments, calculate error/uncertainty and prepare the final demo.

Do not mark a checkpoint complete until it has been built and tested on the intended device and the test evidence is recorded.

## Inspired by the supplied projects

The supplied WeatherLab B2 project is used as a UI reference for persistent colour palettes, light/dark appearance and adaptive layouts. GaitSense does not copy weather-specific domain code.


## MVG-oriented interface expansion (build 2)

This update adds:
- **Route Explorer:** an interactive MapKit map with pan, pinch zoom, zoom controls, route selection, start/finish annotations and automatic route framing.
- **Analytics Lab:** six data-driven visualizations: cadence trend, speed, step-interval CV, elevation gain, distance-vs-cadence scatter, and terrain-distance distribution.
- **Session report:** interactive route map plus GPS elevation and speed profiles for each saved session.
- **Six main destinations:** Overview, Record, Map, Insights, History and Health.
- **App icon:** custom GaitSense icon included in `Assets.xcassets/AppIcon.appiconset`.

### What makes the project academically stronger
The next differentiators should be demonstrated with evidence, not just extra UI:
1. Repeatable flat / uphill / downhill walking protocol, same phone placement and route.
2. Reference measurements: manual step count, measured distance and stopwatch cadence.
3. Error analysis: absolute/relative error, mean and standard deviation across repeated trials.
4. Data-quality labels driven by GPS horizontal/vertical accuracy and missing sensor samples.
5. Compare terrain segments within the same walk and compare repeated sessions.
6. HealthKit comparison only when the iPhone actually has samples; an empty query is not proof of denied access.
7. Export a session report (CSV first; PDF as a stretch goal) with methods, metrics and limitations.

### Map interaction
The Route Explorer uses `Map(position:interactionModes: .all)`, so the user can pinch to zoom and drag to pan. The plus/minus buttons provide additional zoom controls. Routes appear after a session has been recorded with usable GPS samples.

### Important
Charts are intentionally empty until real sessions have been recorded. The app does not ship fabricated walking measurements. Elevation and speed profile charts use saved GPS samples; session-level charts use persisted summary metrics. The app remains a research prototype, not a medical diagnostic tool.


## Tracking modes and pause-aware timing (build 3)

The Settings tab offers three explicit modes. **Auto-finish is now the default**: after the app has detected actual movement, 60 seconds of confirmed stillness automatically ends and saves the session. **Auto-pause** pauses active-time accumulation after the configured stationary interval and resumes when fresh GPS speed indicates movement. **Standard** preserves manual start/finish.

The stationary interval is configurable (30–180 seconds, default 60 seconds), as is the GPS speed threshold (0.2–1.0 m/s, default 0.5 m/s). Automatic detection requires valid, recent GPS speed and acceptable horizontal accuracy. Missing or stale GPS cancels the stationary countdown rather than being interpreted as zero speed. A session must first register movement before automatic inactivity detection can trigger. Automatic finish is therefore dependent on reliable GPS updates; manual finish remains available.

Pause events are persisted with their timestamps and GPS coordinates. The live route and Route Explorer show pause markers; saved session reports retain the pause locations. Active duration is stored separately from wall-clock start/end timestamps. Standard mode continues to count elapsed time and does not automatically pause or finish.

**Validation status:** Source-level implementation added. This environment does not include Xcode/iOS SDK, so an Xcode build and physical-device GPS validation have not been run. Verify on the target iPhone, especially GPS speed stability and SwiftData migration from an existing install, before presenting the feature as field-tested.


## Interface and data-management update (build 4)

- The primary navigation is limited to five tabs. History, Health and Settings are available from the More hub, avoiding the platform-generated overflow tab on iPhone.
- Metric tiles are compact, non-interactive information surfaces; their size and grid adapt to available width.
- The route map zoom controls use the selected route/current map camera region rather than a hard-coded Stockholm coordinate.
- Session reports provide an explicit delete action. History provides a separate delete-all action; both require confirmation.
- The Settings screen includes six colour atmospheres and a persistent light/dark toggle.
- Terrain classification requires usable vertical-accuracy samples and reports unavailable terrain rather than silently treating missing altitude as flat.
- GPS permission is optional for recording. It is only needed for route mapping and GPS-based terrain segmentation.
- No account system, social login, subscription, Stripe integration or paid feature is included. These are intentionally deferred; the app is currently a local-first academic prototype and should not present non-existent purchase/account flows.
- The Xcode target supports iPhone and iPad and allows portrait and landscape orientations. Chart heights respond to compact landscape size classes.
- The project signing Team ID is not hard-coded; configure your own Team in Xcode.
- Validation in this environment: all Swift files passed `swiftc -frontend -parse`; ZIP integrity verified. An Xcode SDK build, unit-test run and physical-device validation were not available here.


## Analysis and longitudinal comparison (build 5)

- Route samples are validated for coordinate bounds, horizontal accuracy, timestamp order, finite values and implausible point-to-point speed before they contribute to distance, route display or terrain analysis.
- Distance uses CMPedometer when it provides a positive distance; validated GPS route distance is the fallback. This avoids selecting an inflated GPS track merely because it is numerically larger.
- Elevation analysis requires positive, bounded vertical accuracy. Small altitude fluctuations and extreme grade outliers are excluded; missing altitude is never labelled as flat terrain.
- Step-interval regularity uses candidate acceleration peaks, rejects implausible intervals and applies a median-absolute-deviation outlier filter. At least four intervals are required before a CV is shown.
- Insights now compares the last 28 days with the preceding 28 days and charts weekly distance over the last eight weeks. These comparisons are descriptive and need enough real saved sessions to become meaningful.
- Regression tests cover median calculation and GPS accuracy/jump rejection.

**Validation status:** Source changes and test cases have been added, but this environment does not include Xcode/iOS SDK. The project has not been built with the iOS SDK or tested on a physical iPhone in this run. Verify auto-finish with real GPS, background behavior, and sensor accuracy on the target device before recording the final demonstration.


## Build 6 — terrain-linked gait analysis and interaction pass

- Terrain windows now associate time-stamped motion frames with each validated route segment. Candidate acceleration peaks are detected within each segment; plausible inter-event intervals are used to estimate segment cadence and interval CV.
- Segment metrics are explicitly exploratory and are not verified foot strikes or clinical gait measures. A segment with too few valid intervals displays an unavailable value rather than a fabricated zero.
- Session report terrain rows are real buttons. Selecting a row opens a segment detail sheet with grade, distance, speed, cadence and interval CV. Measurement-only tiles remain non-interactive.
- Added a regression test with synthetic route/motion samples to exercise segment-level metric association. Synthetic data is used only in the unit test, never shown as app results.
- Existing iPhone/iPad support and portrait/landscape declarations are retained. Responsive chart/map sizing and adaptive grids remain in place.

**Build validation:** Swift frontend syntax parsing and project/plist validation are performed for this package. A complete Xcode/iOS SDK build, XCTest execution, simulator rotation pass and physical-device sensor tests still require Xcode and an iPhone/iPad.
