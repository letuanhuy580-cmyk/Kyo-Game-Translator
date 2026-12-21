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
- Live overlay runtime with separate scan and translation regions, two corner resize handles plus a dedicated hold-to-move grip per region, lock/unlock, adjustable glass opacity, OCR diagnostics and privacy-safe copy-log action in the Menu, scanning pause/resume, rescan and frame reset.
- Overlay orientation follows the host view controller; transparent overlay areas are intended to pass touches through to the game.
- Jailbreak filter now targets the supplied Blue Archive bundle identifier: `com.nexon.bluearchive`.

## Latest CI evidence

- Latest rootful/rootless successful run #180: commit `04c997f7ee59725ecf62de95909ff0b4ef324966` (2026-12-21).
- Source contract tests and native unit tests passed; rootful and rootless package steps passed; artifact #17443174520 contains both .deb packages and extracted dylibs.
- Latest non-jailbreak app-injected dylib run #41: commit `51396ab7f495f4cabd3cef49410e190d1263a487` on `dev/nonjb-injected-dylib`; source validation and build passed; artifact #17443247154 contains the raw universal arm64/arm64e dylib and injection notes.
- The bug-fix release is published at [dev-2026-12-21-fix1](https://github.com/letuanhuy580-cmyk/Kyo-Game-Translator/releases/tag/dev-2026-12-21-fix1).
- Both build workflows have been restored to manual-only (`workflow_dispatch`) after the successful runs.

## Latest bug-fix work — CI passed, device validation pending — 2026-12-21

- AI Context translation now falls back to the active Quick profile when no AI Context profile is selected. The AI Context prompt and mode are still passed through the provider.
- Editing an older saved API account restores an enabled Quick profile if one is missing.
- API Manager now has a visible Đóng control for returning from the full-screen manager.
- Both overlay regions now include a dedicated press-and-hold grip to move the frame; corner handles remain for resizing.
- The in-game Menu now offers a copyable privacy-safe diagnostic log. It records timestamps, OCR event counts, translation mode and error domain/code only; it excludes API keys, recognized text and provider request bodies.
- Overlay hit testing keeps presented Kyo modal controls eligible and returns nil for empty root-background hits so the underlying game window can receive those touches.
- Source contract tests passed for both build branches, native unit tests passed for the jailbreak branch, and both build workflows completed successfully. No target-game identifier was requested or added.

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
