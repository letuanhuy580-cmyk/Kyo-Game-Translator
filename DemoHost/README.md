# Kyo Game Translator — Demo Host

This is a standalone iOS app used to test KGT components without injecting a tweak into a game.

## Included test flows

- Translation Studio: manual text translation using a configured provider.
- Image OCR: the user explicitly selects an image; Vision recognizes text in memory and sends it to the selected translation flow.
- API Manager: add provider credentials and Quick / AI Context connection profiles.
- Floating Panel Preview: shows the current glass panel inside the demo app's own window.

## Safety boundary

The Demo Host does not inject into another app, read another process, capture the live screen, modify game files, or enable Blue Archive integration. The tweak's game filter and inert constructor are unchanged. Dialogue Replacement remains disabled.

No API key is bundled. Add a key only inside the demo app; it is stored using the app's Keychain access group.

## Build and installation

GitHub Actions builds an arm64 iPhone IPA with bundle ID `com.kyo.gametranslator.demo` and minimum iOS version 14.0. The generated development IPA does not include an embedded provisioning profile and must be re-signed with a provisioning profile/certificate valid for the target device before installation.

The CI checks the IPA archive, app bundle, Info.plist and executable architecture. A successful packaging job does not prove the app launches or that photo picker, Keychain, network providers and UI work on a physical device.

## Known limitations

- No live game capture.
- No automatic Blue Archive adapter activation.
- No offline translation model.
- Actual UI layout, photo picker, Keychain behavior, and network provider behavior still require device-side verification.
