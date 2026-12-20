# Kyo Game Translator — preserved non-jailbreak app base

**Archive snapshot:** 2026-12-20  
**Source branch at archive time:** `dev/non-jailbreak-replaykit-pip`  
**Source commit:** `fc2451fc74b12b25191795138ecb9b533a368bd8`  
**CI evidence:** successful Non-JB Build run #10 (GitHub Actions run `50632289500`).

This branch is a preserved baseline for reusing the standalone iOS app architecture in future projects. It is intentionally kept separate from the jailbreak tweak / injected-`.dylib` work.

## What this base contains

- Standalone Objective-C iOS app shell and translation interface.
- ReplayKit Broadcast Upload Extension for user-initiated screen broadcast.
- Vision OCR pipeline with a configurable scan region.
- Shared App Group bridge between the app and broadcast extension.
- Translation pipeline and provider/account infrastructure.
- System-managed Picture in Picture presentation using an AVSampleBufferDisplayLayer.

## Important boundary

This is a companion app with ReplayKit and PiP. It is **not** a transparent overlay injected over another app, and it cannot place a translation panel exactly on top of game dialogue in an unrelated app. PiP is a separate system-managed floating surface.

## Reuse guidance

For a future standalone iOS app, reuse the app shell, translation/provider modules, OCR coordinator, ReplayKit extension and shared-container pattern as appropriate. Change the bundle identifiers, App Group identifier, UI, and target-specific capture logic together. Keep the app and extension entitlements in sync.

The current source tree also includes jailbreak-tweak code. Treat that as a separate target; do not copy tweak bootstrap/filter files into a normal standalone app unless the new project explicitly targets a jailbreak environment.

## Build and validation status

The archive is backed by successful GitHub Actions build run #10, which created the Non-JB IPA artifact. This proves the CI build and packaging checks passed; it does not prove runtime behavior on a physical iPhone, successful ReplayKit broadcasting, live OCR quality, or PiP compatibility on every iOS version.

The GitHub Actions artifact is temporary and expires according to its retention policy. This archived Git branch preserves the source and workflow so the IPA can be rebuilt later.
