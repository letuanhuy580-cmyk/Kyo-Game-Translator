# Kyo Game Translator — Demo Host

The standalone iPhone demo opens directly on one simple screen:

1. Paste or type the source text.
2. Tap Dịch ngay — Vietnamese is the fixed target language.
3. Copy the result or show it in the floating panel preview.

Image OCR is optional and secondary. Tap Chọn ảnh để lấy chữ only when the text is inside an image. The API setup button opens a guided provider flow; after saving a valid provider credential, Kyo automatically creates and selects the Quick → Vietnamese profile.

## API setup

Choose OpenAI, Google Gemini or DeepL. The app opens the provider's official key/help page, then asks for the API key and, where required, the exact Model ID supplied by that provider. DeepL does not need a Model ID in this build. Custom API additionally requires an HTTPS endpoint.

API keys are entered only inside the app and stored in iOS Keychain. Never send keys in chat, commit them to GitHub, or place them in source code. API usage may have quotas or separate charges; follow the provider's age and account requirements, and have a parent/guardian manage any account or billing where required.

## Floating panel boundary

The floating panel in this IPA is attached only to the Demo Host app's own window. It does not read another app's screen, capture live Blue Archive dialogue, inject into a game, or replace game text. Actual in-game capture and overlay are not enabled yet and require a separate verified game adapter.

## Build and installation

GitHub Actions builds an arm64 iPhone IPA with bundle ID com.kyo.gametranslator.demo, display name Kyo Dịch Game, and minimum iOS version 14.0. The generated development IPA does not include an embedded provisioning profile and must be re-signed with a provisioning profile/certificate valid for the target device before installation.

CI checks the IPA archive, app bundle, Info.plist and executable architecture. A successful packaging job does not prove the app launches or that the photo picker, Keychain, network provider and UI work on a physical device.

## Known limitations

- No live game text acquisition.
- No automatic Blue Archive adapter activation.
- No dialogue replacement.
- No offline translation model.
- Provider Model ID/capability discovery is not automatic.
- Physical-device testing is still required.
