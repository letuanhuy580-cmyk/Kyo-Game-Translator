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

## Build

The repository workflow builds an unsigned development IPA using Theos. The IPA must be signed with a provisioning profile for the target device before installation. A successful IPA packaging job verifies archive structure and binary presence, not on-device runtime behavior.

## Known limitations

- No live game capture.
- No automatic Blue Archive adapter activation.
- No offline translation model.
- Actual UI layout, photo picker, Keychain behavior, and network provider behavior still require device-side verification.
