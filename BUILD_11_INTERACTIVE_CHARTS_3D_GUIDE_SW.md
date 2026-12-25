# Build 11 — Interactive charts, 3D learning lab and user guide

## User-facing changes
- Added chart selection for walking speed, step-interval CV, elevation gain and distance-vs-cadence. Tapping a chart category/point reveals the selected walk's timestamp and exact values in a detail panel inside the same chart card.
- Added W1/W2/... identifiers to scatter points so the user can distinguish individual sessions.
- Today's walk-distance chart is explicitly chronological (oldest to newest) and uses "Walk 1", "Walk 2", ... rather than hash-prefixed labels.
- Route intelligence now always renders an interactive MapKit map. Before a route exists, an unobtrusive overlay explains that the route will appear when GPS samples are collected. No location permission is requested merely to display the map.
- Added an interactive SceneKit 3D learning lab under More. The model shows a conceptual sensor/phone, route ribbon and elevation landscape. Users can orbit and zoom the 3D scene and switch between GPS, elevation, motion and cadence explanations.
- Added a dedicated User Guide page under More with onboarding, permissions, recording, route, charts and data-quality guidance.
- Preserved existing recording, GPS collection, session persistence, HealthKit and analysis calculations.

## Data interpretation note
Step-based values such as cadence and step-interval CV are intended for walking sessions with reliable step detection. They should not be interpreted as gait metrics for cycling. GPS speed and altitude can still be useful for other activities, but remain estimates.

## Validation
All Swift source files passed `swiftc -frontend -parse` syntax parsing in this environment. This is not a full Xcode/iOS SDK build. The SceneKit view, Swift Charts selection interactions and MapKit rendering must be built and exercised in Xcode on the target iPhone before presentation.
