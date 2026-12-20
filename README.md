# Kyo Game Translator

Development branch: `dev/theos-scaffold`. Target platform: jailbroken iOS. Default translation language: Vietnamese.

## Runtime flow

Kyo is a visual, read-only game translator. After the tweak is injected into a supported game process, it adds two independent on-screen regions:

1. **Scan region** — move and pinch-resize it over the text that should be read.
2. **Translation region** — move and pinch-resize it independently; it starts aligned with the scan region and displays the Vietnamese result on a translucent glass background.

The live runtime takes an in-memory image of the host game's own `UIWindow`, crops only the selected scan region, runs Apple Vision OCR, and translates only when the recognized source text changes. The capture is taken from the host game window before the separate, higher-level translation overlay is drawn, avoiding OCR feedback from the translation itself.

The small toolbar includes:
- **Khóa / Mở khóa** — freezes both regions and hides editing controls. While locked, taps inside the translation region are consumed to avoid activating game controls underneath; taps outside that region pass through to the game. A small K bubble reopens editing.
- **Quét** — pauses or resumes the periodic scan.
- **Đọc** — optionally reads new Vietnamese translations with iOS speech.
- **Kính** — cycles the glass overlay opacity.

## Current implementation boundaries

- The game integration is visual only: no gameplay methods are hooked, no game memory is read or written, no game files or server behavior are changed, and no anti-cheat or platform protection is bypassed.
- Screen acquisition uses the public UIKit `drawViewHierarchyInRect:afterScreenUpdates:` API on the host window. Some games (especially renderers that do not expose their content to UIKit snapshots) may return a blank or incomplete image. This is a device/game-specific compatibility check, not something the build can guarantee.
- The runtime uses a 1.25-second capture interval. OCR is limited to the selected region; translation requests are deduplicated while the recognized text remains unchanged.
- Provider credentials and Quick → Vietnamese profiles are still configured through the existing API Manager and Keychain-backed credential vault. A Quick profile must be configured before live translation can succeed.
- The standalone Demo Host IPA remains a UI/service sandbox. It cannot read another app's screen and is not the injected game build.

## Injection target

The current `KyoGameTranslator.plist` still contains the old placeholder bundle filter `com.example.bluearchive`; it is **not** configured for an arbitrary test game. The generic `KyoGameTranslator.dylib` can be built for a manually selected test process, but a package intended for normal tweak-loader installation must be rebuilt with the test game's actual bundle identifier. Do not install the placeholder-filtered package expecting it to attach to another game.

## Providers and credentials

Supported provider adapters: OpenAI Chat Completions, Google Gemini, DeepL, and Custom HTTPS JSON API. Offline translation remains unavailable until a local model is bundled. API usage may have provider quotas or fees; follow provider age/account requirements. Never commit keys, tokens, cookies, or secrets. A jailbroken device cannot guarantee absolute secret protection.

## Build outputs

GitHub Actions builds rootful and rootless tweak packages and extracts the corresponding `KyoGameTranslator.dylib`. It also builds a separate Demo Host IPA. Build success verifies compile/package structure; it does not prove that a particular game's renderer can be captured or that a specific jailbreak/injection tool can load the binary on-device.

See `DEVELOPMENT.md`, `TECHNICAL_SPEC.md`, `tests/MANUAL_ACCEPTANCE.md`, and `IMPLEMENTATION_STATUS.md` for additional project notes.
