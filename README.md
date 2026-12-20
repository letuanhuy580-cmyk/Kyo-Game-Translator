# Kyo Game Translator

Design target: V1.0. Development branch: dev/theos-scaffold.
Platform: iOS jailbreak. First game target: Blue Archive.
Release outputs: tweak dylib and deb, plus a separate standalone Demo Host IPA for safe UI/service testing.

Kyo Game Translator is designed to translate game text into Vietnamese with a small floating panel. The development demo now prioritizes one simple flow: enter or paste text → tap Dịch ngay → copy or show the translation in an in-app floating panel.

## Product decisions
- Premium Glass UI: dark navy and translucent glass.
- Vietnamese is the default and fixed target language in the simple translation screen.
- Primary mode: Quick. AI Context and Hybrid remain advanced routing options in the underlying engine, not required controls on the main screen.
- Display targets: floating panel and presentation-layer text replacement only where compatible and tested.
- Provider targets: OpenAI API, Gemini, DeepL, Custom HTTPS API and a future Offline engine.
- BYOK credentials are stored in iOS Keychain; fallback is explicitly user-authorized.
- Languages, models, quotas and pricing depend on provider capabilities and account terms. Offline translation requires a real local model.

## Current source scaffold
- Theos tweak target and PreferenceLoader bundle target.
- Simplified Vietnamese quick-translation UI with one source-text box, one Dịch ngay button, copy and in-app floating-panel preview.
- Optional photo-picker OCR is secondary; it extracts text from an image explicitly selected by the user.
- Guided API setup for OpenAI, Gemini and DeepL; the app opens official provider help/key pages, then accepts a key and required Model ID.
- Saving a provider credential automatically creates and selects a Quick → Vietnamese profile.
- Keychain Credential Vault, provider account store and connection profile store.
- HTTP adapters for OpenAI Chat Completions, Gemini generateContent, DeepL translate and Custom HTTPS JSON API.
- Draggable, pinch-resizable, collapsible Premium Glass panel and explicit host-window overlay coordinator.
- Blue Archive adapter remains fail-closed; the tweak entry point is still inert.
- GitHub Actions builds rootful/rootless tweak packages and a separately published Demo Host IPA.

## Game integration limits
The standalone IPA only shows its floating panel inside its own app window. It does not capture another app's screen, access another process, modify game files, change server/gameplay behavior or bypass anti-cheat. The game filter remains the placeholder com.example.bluearchive, not a verified Blue Archive bundle ID. The tweak entry point is inert. Actual in-game text acquisition, overlay attachment and Dialogue Replacement are not enabled.

## Security
Do not commit API keys, tokens, cookies or secrets. Credentials are stored in iOS Keychain; metadata/profile settings are stored separately without keys. A jailbroken device is not an environment with absolute secret protection. API usage may have separate quota or fees; follow provider age/account requirements.

## Build and test status
CI run #110 passed the source contract tests, native tests, rootful/rootless tweak builds and the separate Demo Host IPA packaging step. The latest UI changes are being validated in the current development build. Successful IPA packaging verifies archive structure and architecture only; device runtime still needs testing.

See DEVELOPMENT.md, TECHNICAL_SPEC.md, tests/MANUAL_ACCEPTANCE.md and IMPLEMENTATION_STATUS.md for modules and limitations.
