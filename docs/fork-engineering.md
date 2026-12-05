# Fork engineering checkpoint

Upstream baseline: `41de9fdb32008ad9203dd6aff54a95170a9d4615` (2026-12-05).
Keep master as an upstream reference and develop on fork/development.

## Samsung preset correction
The upstream profile generator requires Linux CPU governors even though Samsung's
supported SDK driver provides ordered CPU/GPU levels without governors. The result
is an empty list. This patch gates the new level-based branch on a supported
integer-level driver without governor support. The governor field remains
serialized for compatibility; unsupported selectors are hidden and profile
application no longer requests a governor on unsupported drivers.

Balanced leaves CPU/GPU bounds open. Power Save caps to the middle tier; Performance
requests a moderate minimum tier. These are diagnostic starting points, not
calibrated device-performance claims. Existing Linux governor logic is unchanged.
Physical device validation, SDK request ordering/failure handling and sustained
performance measurements remain outstanding.

Targeted tests:
`./gradlew :app:testModernDebugUnitTest --tests 'app.gamenative.powercontrol.PowerProfilesCapabilityTest'`

## Build and distribution gates
- Baseline compilation and unit tests must pass before claiming a working APK.
- Do not redistribute restricted native shims or third-party SDKs without rights.
- Do not use upstream signing keys or service credentials. A separately signed
  APK cannot update the official package. Do not uninstall the official APK
  or delete existing containers merely to test this fork.
- A distinct package ID must be validated against provider authorities, data paths,
  native launchers, and all runtime dependencies before side-by-side installation.
- Public releases require a dependency/license inventory, reproducible provenance,
  a stable signing process and on-device smoke tests.

## Next work
1. Establish isolated CI and a safe installable baseline.
2. Validate the Samsung correction on hardware, including application of bounds.
3. Introduce typed global configuration inheritance, preserving game overrides.
4. Capture sustained performance and input-to-presentation evidence before tuning.
