# Build 10 — English UI, clearer charts and rotation

## Changes
- Standardized the Dashboard's remaining Swedish UI copy to English.
- Removed the unsupported live gait-symmetry readout and its explanatory placeholder.
- Removed HealthKit walking-asymmetry from the app's requested metric list; the app no longer presents symmetry as a measurement.
- Reworked walking-speed, step-regularity (CV), and elevation-gain charts to use one categorical entry per saved walk. This avoids bars sharing a calendar-day x-position and visually covering one another when multiple walks occur on the same day.
- CV is now compared by saved walk/session rather than presented as a time-series with a misleadingly continuous time axis.
- Added a Metrics & methodology page under More to explain estimates, limitations, data quality and privacy.
- Confirmed the Info.plist already supports portrait and both landscape orientations on iPhone and iPad. No portrait-only restriction was added.

## Validation
All Swift source files passed `swiftc -frontend -parse` syntax parsing in this environment. This is not a full Xcode/iOS SDK build and does not replace testing on the target iPhone.
