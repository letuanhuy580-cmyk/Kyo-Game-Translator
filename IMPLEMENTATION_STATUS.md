# Kyo Game Translator — implementation status

Last reviewed: 2026-12-21  
Branch: `dev/theos-scaffold`  
Product target: V1.0 · Blue Archive first · jailbreak rootful/rootless and app-injected non-JB dylib

## Implemented in source

- Theos tweak and PreferenceLoader bundle, Settings entry, API Manager and Translation Studio.
- Multiple provider accounts and connection profiles; credentials are stored through the iOS Keychain.
- OpenAI, Gemini, DeepL and custom HTTPS provider adapters; explicit Quick, AI Context and Hybrid routing.
- Model picker for supported provider presets, plus custom Model ID entry.
- AI game-context editor. The context is only added to AI Context / Hybrid requests.
- Vision OCR adapter, normalized text bounds and confidence reporting.
- Live overlay runtime with separate scan and translation regions, two corner resize handles per region, lock/unlock, adjustable glass opacity, OCR diagnostics in the Menu, scanning pause/resume, rescan and frame reset.
- Overlay orientation follows the host view controller; transparent overlay areas are intended to pass touches through to the game.
- Jailbreak filter now targets the supplied Blue Archive bundle identifier: `com.nexon.bluearchive`.

## Latest CI evidence

- Latest rootful/rootless successful run #179: commit `518d4755b35a0d221471d52f9ad5c3a4d0600a76` (2026-12-21).
- Source contract tests and native unit tests passed.
- Rootful and rootless package steps passed; the artifact includes both .deb packages and extracted dylibs.
- The packaged tweak filter now targets `com.nexon.bluearchive`.
- Latest non-jailbreak app-injected dylib run #40: commit `80c93367ee5440520fadd67a5cd94a6c26a21222` on `dev/nonjb-injected-dylib`; source validation and build passed. The artifact contains a raw universal arm64/arm64e dylib plus its injection notes.
- Both workflow files are back to manual-only (`workflow_dispatch`) after these runs; no automatic push trigger was left enabled.

## Latest bug-fix work in progress — 2026-12-21

- AI Context translation now falls back to the active Quick profile when no AI Context profile is selected. The AI Context prompt and mode are still passed through the provider.
- Editing an older saved API account restores an enabled Quick profile if one is missing.
- API Manager now has a visible Đóng control for returning from the full-screen manager.
- Both overlay regions now include a dedicated press-and-hold grip to move the frame; corner handles remain for resizing.
- The in-game Menu now offers a copyable privacy-safe diagnostic log. It records timestamps, OCR event counts, translation mode and error domain/code only; it excludes API keys, recognized text and provider request bodies.
- The runtime keeps the overlay window's standard root-background pass-through behavior so presented Kyo modal controls are not rejected by an over-restrictive hit test.
- These source changes are not yet certified by a new CI run or by on-device testing. The host game's touch behavior must still be manually verified on the target app/device. No alternate game identifier was requested or added.

## Not yet proven on a real device/game

- The runtime captures the host UIKit window with `drawViewHierarchyInRect:`. It may not include content rendered directly by Metal/Unity or another GPU surface. Therefore OCR recognition of actual Blue Archive dialogue is not yet confirmed.
- Touch passthrough, orientation changes, resize handles and overlay behavior are source-tested but still need manual testing inside Blue Archive on the target iOS/jailbreak combination.
- The actual app launch, crash behavior, API requests with the user's own provider account and end-to-end dialogue translation have not been certified on-device.
- The offline provider is deliberately unavailable in this build; no built-in free on-device translation model is included.
- Dialogue replacement remains disabled until a per-version compatibility record exists.

## Non-jailbreak boundary

The non-JB artifact is a raw Mach-O dylib. It must be embedded into an app-specific IPA by an authorized workflow and the modified app must be re-signed. A loose dylib cannot be loaded by iOS simply by copying it to Files. App integrity protections may reject modified games.

## Release gates

1. Test the rootful or rootless package install and preference pane on the target jailbreak device.
2. Confirm whether the actual Blue Archive render surface is visible to the current screenshot/OCR path.
3. Test touch passthrough, orientation, frame resizing, lock, Menu diagnostics and live API translation in-game.
4. Keep dialogue replacement disabled until explicit version compatibility testing is completed.

A successful CI build proves compilation and packaging only. It does not prove game compatibility or on-device runtime correctness.
