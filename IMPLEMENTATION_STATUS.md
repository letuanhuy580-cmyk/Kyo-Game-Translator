# Kyo Game Translator — implementation status

Last reviewed: 2026-12-20  
Branch: `dev/theos-scaffold`  
Product target: V1.0 · iOS jailbreak · Blue Archive first · `.dylib` + `.deb`

## Verified repository state

The development branch contains native Objective-C source for a Theos tweak and PreferenceLoader bundle. The source has compile-level implementations for the provider manager, credentials/profiles, HTTP translation adapters and manual Translation Studio. These are source-level implementations, not proof of successful use on an iPhone.

### Implemented in source

- Theos Makefile, Debian package metadata, tweak filter and PreferenceLoader bundle metadata.
- Settings page with navigation to Translation Studio and API Manager.
- Keychain credential storage, provider-account metadata and connection-profile persistence.
- Multiple account entries per provider and profiles that can reference a credential.
- Provider request adapters for OpenAI Chat Completions, Gemini generateContent, DeepL translate and a documented Custom HTTPS JSON contract.
- Manual translation using Quick, AI Context and Hybrid (Quick first, then optional AI refinement).
- A consent-gated API Manager connection test using only a fixed English test phrase.
- A Premium Glass floating-panel view class and a fail-closed Blue Archive adapter.

## CI evidence

- Successful run #71: commit `78f22c399caeb4494f8ef89dc8041e29fff8665d`.
- GitHub Actions completed both rootful and rootless package steps and uploaded four files: one `.deb` and one extracted `.dylib` for each package scheme.
- Artifact recorded by GitHub: `kyo-game-translator-deb`, 368,052 bytes, SHA-256 `2707962a3f5f69a5785acb97ba1d371278485fdc32da8c382ef1fcbc25acc5b6`.
- This successful run predates the API Manager connection-test commit. The next successful CI run must compile that change before it is considered build-verified.

## Not implemented or not runtime-verified

- No actual Blue Archive text capture, OCR engine, in-game overlay coordinator, runtime floating overlay or Dialogue Replacement.
- No real offline translation model.
- No persistent translation cache, glossary or character-context store.
- No provider capability/model discovery or reliable quota/usage reporting.
- No automated unit/integration test target yet.
- PreferenceLoader loading and settings interactions have not been verified on a jailbroken iPhone.
- No Blue Archive bundle identifier or game-version compatibility record has been verified. The filter still uses `com.example.bluearchive` and the tweak constructor remains intentionally inert.

## Installation warning

Do not treat the current artifact as a usable Blue Archive translator. It is a development scaffold for compiling and inspecting the Settings/API components. Actual in-game integration remains disabled until tested safely on a dedicated test setup.

## Next release gates

1. Compile and inspect the consent-gated connection test.
2. Add automated tests for provider response parsing, credential/profile behavior and translation routing.
3. Add runtime verification instructions for PreferenceLoader on the user's jailbreak/bootstrap.
4. Build capture/OCR as a separate read-only adapter; keep in-game hook/integration disabled until game/version compatibility is established.
