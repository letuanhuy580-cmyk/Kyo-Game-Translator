# ML Kit Translation integration gate

Status: evaluated, not enabled in the injected dylib yet.

## Why this is a separate integration step

Google's official iOS Translation SDK is distributed as the CocoaPods dependency
`GoogleMLKit/Translate`. Its documented setup uses a Podfile and an Xcode
workspace. The current Kyo Game Translator injected build is a Theos Makefile
build that produces one app-injectable `.dylib`; it does not currently build
or embed CocoaPods frameworks.

The official SDK's translation models are downloaded separately at runtime.
Google documents model downloads of roughly 30 MB and translator memory use of
roughly 30–150 MB. The app must manage network conditions and avoid holding
many translator instances at once.

## Required proof before enabling ML Kit

1. Build the official pinned GoogleMLKit Translate dependency for iOS device
   architectures in a reproducible CI job.
2. Determine whether every required vendor framework can be statically linked
   into the injected dylib. Do not ship a dylib with unresolved non-system
   framework dependencies.
3. Verify arm64 and arm64e linkage, loadability inside a third-party host app,
   and that the result does not require a separate dynamic framework to be
   embedded or re-signed.
4. If any resource bundle is required, include it in the injection package and
   verify the host app can locate it at runtime.
5. Implement explicit ja-to-vi model readiness/download state, Wi-Fi-first
   download behavior, cancellation, one reusable translator instance, and
   memory cleanup.
6. Only after the above gates pass, add ML Kit to the automatic fallback chain:
   Apple Translation -> ML Kit -> a clear on-screen failure state.

## Dependency policy

Use Google's official CocoaPods distribution unless a supported distribution
path is established. Do not silently rely on an unofficial community Swift
Package wrapper for a production injected build.

## Current fallback behavior

Until the integration gates pass, Apple Translation remains the only built-in
on-device translator. The runtime now surfaces a stable failure category and
marks an old translation as stale rather than presenting it as current.
