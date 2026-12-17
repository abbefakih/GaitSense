# CONTEXT.md — Course and Device Constraints

- Lab C asks for a larger application applying existing data-analysis methods to sensor data to find patterns and insights for sports and/or health.
- Work is completed in groups of 2–3 students.
- Approved idea: GaitSense, an iOS walking-pattern and terrain analysis app.
- Target device: iPhone 14 Pro Max.
- Native stack: Swift, SwiftUI, Core Motion, Core Location, MapKit, HealthKit, SwiftData, CloudKit and Swift Charts.
- No external BLE sensor is planned for Lab C.
- Main experiment: repeated walking on flat ground, uphill and downhill.
- Final presentation: approximately 10 minutes excluding questions; a demo video up to 3 minutes is recommended.
- The 5-minute seminar on December 8 was completed and the project idea was approved; implementation must now be expanded beyond the minimum proposal.
- The course brief supplied in the conversation does not include the full formal MVG grading rubric. Do not promise a grade; map implementation and evidence to the rubric when it is available.
- The app must be explainable at the oral examination. Students must understand all generated code and test it themselves.


## Tracking settings (build 3)
The app starts in Standard mode by default. A Settings tab lets the user choose Standard, Auto-pause or Auto-finish. Auto modes use configurable stationary duration (default 10 seconds) and GPS speed threshold (default 0.5 m/s). Auto-pause excludes pauses from active duration and resumes on movement; Auto-finish automatically saves after the stationary interval. Pause events are stored with GPS coordinates and shown on maps. Xcode and on-device verification are still required.
