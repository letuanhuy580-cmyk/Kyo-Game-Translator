# Kyo Game Translator

Design target: V1.0. Development branch: dev/theos-scaffold.
Platform: iOS jailbreak. First game target: Blue Archive.
Release outputs: dylib and deb.

Kyo Game Translator is a game text translation tweak. The design includes Floating Translation Panel, Dialogue Replacement when compatible, Quick / AI Context / Hybrid, OCR fallback and multiple translation providers/credentials.

## Product decisions
- Premium Glass UI: dark navy and translucent glass.
- Two display modes: floating panel and presentation-layer text replacement only where tested.
- Provider targets: OpenAI API, Gemini, DeepL, Custom API and Offline engine.
- BYOK, multiple credentials and connection profiles; fallback is explicitly user-authorized.
- Languages are limited to actual provider/model/engine capabilities. Free quotas depend on provider policy. Offline translation requires a real local model.

## Current source scaffold
- Theos tweak target and PreferenceLoader bundle target.
- iOS Settings entry opens Translation Studio and Engine / API Manager.
- Asynchronous translation pipeline and Quick / AI Context / Hybrid routing.
- HTTP adapters for OpenAI, Gemini, DeepL and Custom HTTPS JSON API.
- Keychain Credential Vault, provider account store and connection profile store.
- API Manager supports multiple provider credentials/profiles and a confirm-before-send connection test; Translation Studio supports manual text testing.
- Translation Studio imports user-selected images through the iOS photo picker and routes in-memory Vision OCR results into Quick / AI Context / Hybrid; results include confidence and normalized bounds.
- Draggable, pinch-resizable, collapsible Premium Glass panel and explicit host-window overlay coordinator.
- Blue Archive adapter remains fail-closed; the tweak entry point is still inert.
- GitHub Actions builds rootful/rootless packages and publishes both deb and dylib binaries.

## Game integration limits
Does not modify gameplay, account/server data, game files or network protocol; does not bypass anti-cheat or security controls. The game filter remains the placeholder com.example.bluearchive, not a verified Blue Archive bundle ID. The tweak entry point is inert; the OCR module does not acquire screenshots, and the overlay coordinator is not yet wired to Blue Archive. Actual in-game capture and Dialogue Replacement are not enabled.

## Security
Do not commit API keys, tokens, cookies or secrets. Credentials are stored in iOS Keychain; metadata/profile settings are stored separately without keys. A jailbroken device is not an environment with absolute secret protection. See SECURITY.md.

## Build and test status
The current source has passed rootful and rootless Theos compilation and produced a GitHub Actions artifact. The Preference Bundle navigation is now included in a new development commit and must pass its own CI build and runtime test. Build success does not prove device compatibility or game integration.

See DEVELOPMENT.md, TECHNICAL_SPEC.md and tests/MANUAL_ACCEPTANCE.md for modules and limitations.


See [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) for the verified implementation and build state. Source-level features are not considered runtime-tested until validated on a jailbroken device.
