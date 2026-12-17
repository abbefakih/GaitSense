# STYLE.md — GaitSense Engineering Standards

## Architecture
- SwiftUI Views render state and forward user actions; they do not call hardware APIs directly.
- ViewModels coordinate app flows and expose observable UI state.
- Services wrap Apple frameworks and own permissions/lifecycle of each data source.
- Analysis code should be deterministic and testable without hardware.
- SwiftData persistence is accessed through model context/repositories, not from sensor callbacks.

## Code quality
- Prefer small types with one responsibility and explicit names.
- Use typed errors and user-readable states; do not silently swallow errors.
- Avoid force unwraps, except where a platform invariant is documented and unavoidable.
- Keep sensor callbacks lightweight; move UI state changes to MainActor.
- Store timestamps with samples and preserve source/quality metadata.
- Use SI units internally: meters, seconds, meters/second, radians/second.

## UI craft
- Dark editorial visual system with high contrast, mint/cyan/amber semantic accents.
- Use consistent card radius, spacing, typography hierarchy and chart labels.
- Every data surface needs loading, empty, permission-denied and error states.
- Avoid presenting illustrative values as real user measurements.
- Show data quality and source labels near derived results.

## Research integrity
- Never claim gait asymmetry from a single phone unless validated with suitable reference instrumentation.
- Acceleration peaks are candidate steps until validated.
- Do not interpret CV as a clinical balance score.
- Distinguish GPS altitude from barometric relative altitude.
- Report sample size, repetitions, means, standard deviations and measurement limitations.
