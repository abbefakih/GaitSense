# GaitSense — Living Specification (Lab C)

## AI meta-instructions
- Read `SPEC.md`, `STYLE.md`, `CONTEXT.md` and `README.md` before changing code.
- Use English for identifiers, comments and technical documentation. User-facing app copy is English in this starter; localization can be added later.
- Never mark a requirement complete without a build and test performed by the students.
- Distinguish measured, derived, estimated and unavailable values in UI and reports.
- Never invent experimental results or claim medical validity.
- Explain non-trivial code, edge cases and oral-exam relevance after each implementation step.
- At the end of each work session, update the decision log, plan, test evidence and AI collaboration log.

## Project facts
| Field | Decision |
|---|---|
| Course | Lab C |
| Platform | iOS / Swift / SwiftUI |
| Device | iPhone 14 Pro Max |
| Research theme | Terrain effects on gait characteristics |
| Health | HealthKit read-only, full planned integration |
| GPS / map | Core Location + MapKit, advanced route analysis |
| Persistence | Local SwiftData (CloudKit disabled in this build) |
| Experiment | Flat vs uphill vs downhill |
| Architecture | MVVM + services + analysis layer + persistence |

## Research question
How do terrain, walking speed and elevation relate to cadence, average step length and step-interval regularity?

## Requirements
| ID | Requirement | Status |
|---|---|---|
| G-01 | Capture device motion with timestamps during a session. | [ ] |
| G-02 | Capture GPS points and reject invalid/low-quality points. | [ ] |
| G-03 | Read pedometer steps and distance where available. | [ ] |
| G-04 | Display a live route on MapKit. | [ ] |
| G-05 | Calculate cadence, average step length and step-interval CV. | [ ] |
| G-06 | Estimate elevation gain/loss and terrain segments with quality checks. | [ ] |
| G-07 | Request HealthKit read access and query supported walking metrics. | [ ] |
| G-08 | Persist completed sessions and reload history. | [ ] |
| G-09 | Provide charts and session comparisons. | [ ] |
| G-10 | Validate step count, distance, GPS and altitude against references. | [ ] |
| G-11 | Complete repeated flat/uphill/downhill experiment. | [ ] |
| G-12 | Verify CloudKit sync on supported signed devices. | [ ] |
| G-13 | Provide clear permission, empty, loading and error states. | [ ] |
| G-14 | Export anonymized session data for analysis. | [ ] |

## Data provenance labels
- **Measured:** Core Motion samples, Core Location samples, CMPedometer samples, HealthKit samples.
- **Derived:** cadence from steps/time; average step length from distance/steps; speed from distance/time.
- **Estimated:** acceleration peak intervals, terrain class from GPS altitude slope.
- **Unavailable:** data missing due to permissions, hardware, sampling or no stored samples.

## Decision log
| Date | Decision | Reason |
|---|---|---|
| 2026-12-11 | SwiftUI native iOS app; iPhone 14 Pro Max target | Matches selected platform and hardware. |
| 2026-12-11 | MVVM + dedicated services and pure analysis types | Testability and oral-exam clarity. |
| 2026-12-11 | No external BLE sensor in Lab C | Use phone sensors only. |
| 2026-12-11 | SwiftData + CloudKit automatic configuration | Local-first data with optional iCloud sync after entitlement setup. |

## Plan
| Phase | Deliverable | Status |
|---|---|---|
| 1 | Sensor capture, project structure, first saved session | In progress |
| 2 | Advanced GPS route, altitude profile and MapKit | Pending |
| 3 | HealthKit integration verified on device | Pending |
| 4 | Validated gait detection and analysis | Pending |
| 5 | History, charts, comparison, CloudKit and export | Pending |
| 6 | Experiment, statistics, test report and final demo | Pending |

## End-of-session checkpoint
1. Summarize files changed and functionality added.
2. Record exact Xcode build result and device/simulator used.
3. Run relevant unit/UI tests and record real outcomes only.
4. Update requirement statuses only when verified.
5. Update the decision log and this phase plan.
6. Add a dated entry to `docs/LLM_PROCESS.md`.
7. Record oral-exam questions the team can now answer.


## Tracking preferences and inactivity handling (build 3)
| ID | Requirement | Implementation |
|---|---|---|
| G-15 | Standard tracking remains the initial default. | Implemented in app preferences; manual stop remains unchanged. |
| G-16 | User can select Standard, Auto-pause or Auto-finish in Settings. | Implemented; selection persists with AppStorage/UserDefaults. |
| G-17 | Stationary threshold is configurable, default 10 seconds. | Implemented, 5–30 seconds. |
| G-18 | GPS speed threshold is configurable. | Implemented, default 0.5 m/s. |
| G-19 | Auto-pause excludes stationary intervals from active duration and resumes on movement. | Implemented; requires fresh valid GPS speed. |
| G-20 | Auto-finish saves after the stationary threshold and excludes that terminal interval. | Implemented; requires prior detected movement and fresh valid GPS speed. |
| G-21 | Pause timestamps and locations persist and render as map annotations. | Implemented in session model, live map and route/session maps. |

Build/test evidence: code changes are packaged, but no Xcode build or physical-device test was possible in the generation environment. Do not mark the features as field-validated until the target iPhone test is complete.


## Interface/data update (build 4)
- Five primary tabs; History, Health and Settings are routed through More to keep navigation consistent on iPhone and iPad.
- Persistent palette and light/dark preferences use UserDefaults/AppStorage.
- Route map zoom is centred on the selected route/current map region, never a hard-coded city.
- Recording can proceed without GPS; route and terrain are optional location-dependent features.
- Session deletion and delete-all-history are available with confirmation.
- Terrain distribution only includes segments with valid altitude accuracy; absent altitude is not classified as flat.
- iPhone/iPad device families and portrait/landscape orientations are enabled. Landscape chart heights adapt to compact vertical size class.
- Apple sign-in, account deletion and in-app purchases are out of scope until the app has accounts or paid entitlements.
