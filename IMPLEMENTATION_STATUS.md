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

- Rootful/rootless successful run #178: commit `de5abcb689dc6ac5659e42a9b0cf1f8055b4be8b`.
- Source contract tests and native unit tests passed.
- Rootful and rootless package steps passed and uploaded the package plus extracted dylibs.
- This successful run predates the follow-up Blue Archive filter correction on 2026-12-21. A new package build is required for the corrected filter to be present in the installable .deb.

## Not yet proven on a real device/game

- The runtime captures the host UIKit window with `drawViewHierarchyInRect:`. It may not include content rendered directly by Metal/Unity or another GPU surface. Therefore OCR recognition of actual Blue Archive dialogue is not yet confirmed.
- Touch passthrough, orientation changes, resize handles and overlay behavior are source-tested but still need manual testing inside Blue Archive on the target iOS/jailbreak combination.
- The actual app launch, crash behavior, API requests with the user's own provider account and end-to-end dialogue translation have not been certified on-device.
- The offline provider is deliberately unavailable in this build; no built-in free on-device translation model is included.
- Dialogue replacement remains disabled until a per-version compatibility record exists.

## Non-jailbreak boundary

The non-JB artifact is a raw Mach-O dylib. It must be embedded into an app-specific IPA by an authorized workflow and the modified app must be re-signed. A loose dylib cannot be loaded by iOS simply by copying it to Files. App integrity protections may reject modified games.

## Release gates

1. Rebuild the jailbreak .deb after the Blue Archive filter correction.
2. Test the package install and preference pane on the target jailbreak device.
3. Confirm whether the actual Blue Archive render surface is visible to the current screenshot/OCR path.
4. Test touch passthrough, orientation, frame resizing, lock, Menu diagnostics and live API translation in-game.
5. Keep dialogue replacement disabled until explicit version compatibility testing is completed.

A successful CI build proves compilation and packaging only. It does not prove game compatibility or on-device runtime correctness.
