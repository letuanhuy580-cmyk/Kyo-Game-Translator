# Non-jailbreak app-injected dylib build

This branch produces a standalone **Mach-O dylib** for an app-specific IPA injection workflow. It does not produce an IPA and does not inject into an already-running stock game.

## What the artifact is

- `KyoGameTranslator.dylib`: universal iOS dynamic library built for `arm64` and `arm64e`, with an iOS 15.0 deployment target.
- The artifact intentionally excludes the jailbreak `.deb` package and the Demo Host IPA.
- The library does not link against MobileSubstrate, Substitute, or ElleKit.

## How non-jailbreak loading works

A non-jailbroken iOS device will not load a loose `.dylib` merely because it is copied to Files. A compatible IPA modification/signing workflow must add the library to the target app bundle, make the app executable load it, re-sign the modified app (including nested code as required), and install that signed IPA. This is app-specific packaging, not live injection into an unmodified app.

Only modify apps you are authorized to modify. Some games reject modified app bundles or may stop working after modification. This project does not bypass anti-cheat, integrity checks, or app protections.

## Important runtime limitations

- The overlay bootstrap includes a Menu button. The menu exposes current OCR status and the latest recognized text, can trigger a new OCR pass, resets the scan/translation frames, and opens the in-game API / Model manager. The overlay root controller follows the host app's supported orientation mask and refreshes frame layout when the host window changes size.
- The screen reader snapshots the host UIKit view hierarchy using the public `drawViewHierarchyInRect:` API. Games rendered primarily through Metal/Unity may not expose their actual game frame to that API. A successful library load therefore does not prove that OCR will see the dialogue.
- Live translation requires an enabled Quick provider profile and its credential. Use Menu → Dịch vụ / API và Model inside the injected app to create and test a provider account. Each saved account can have its own API key and model identifier; a newly saved account automatically creates and activates a Quick profile. The game container has its own app preferences, so configure the connection inside the target app after injection.
- The placeholder bundle filter in `KyoGameTranslator.plist` is for jailbreak tweak loaders. App-specific IPA injection tools generally load the library through the modified app executable instead; follow the chosen tool's own manifest and signing requirements.

## Validation

CI verifies source contracts, builds the rootless Theos target, extracts the raw dylib, checks the required CPU architectures, and checks that jailbreak substrate libraries are not linked. CI does not install or run the library on an iPhone and cannot certify compatibility with a particular game.
