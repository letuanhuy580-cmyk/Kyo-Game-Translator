# Development notes

## Branch and build

Development takes place on `dev/theos-scaffold`; the product/technical baseline remains on `main`.

Requirements: macOS, Xcode command line tools, Theos, supported iOS SDK, `ldid`, `xz` and Debian packaging tools.

Rootful:
```sh
make clean package FINALPACKAGE=1
```

Rootless:
```sh
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
```

GitHub Actions builds both schemes and uploads a `.deb` artifact. Run `make clean` when changing package schemes.

## Implemented scaffold modules

- Theos Makefile, Debian metadata, inert tweak entry point and placeholder game filter.
- Provider-neutral asynchronous translation pipeline.
- HTTP provider adapter for OpenAI Chat Completions, Gemini generateContent, DeepL translate and a documented custom JSON response shape.
- Keychain credential vault; provider account metadata and connection profiles stored separately from secrets.
- API Manager UI to save credentials, create Quick/AI Context profiles and delete credentials/profiles.
- Translation Studio UI for manual text tests using Quick, AI Context and two-stage Hybrid routing.
- Premium Glass floating panel view and initial Settings screen.
- Blue Archive compatibility adapter that fails closed while no version has been verified.

## Provider request contract

- OpenAI: Chat Completions endpoint; model identifier supplied by user.
- Gemini: generateContent endpoint; API key sent using the `x-goog-api-key` header.
- DeepL: API Free endpoint by default; user may provide a custom HTTPS endpoint for another account region/plan. The API Manager uses an internal `default` model label because this adapter does not send a model field to DeepL.
- Custom: HTTPS POST JSON with `model`, `text`, `source_language`, `target_language`, and `mode`; Hybrid refinement also includes `quick_translation`. Response may return `translated_text` or `translation` (also supported under `data`).
- Offline: shown as unavailable until a genuine local translation model/runtime is integrated.

Provider/model capability discovery, quota/usage reporting and automated connection testing are not implemented yet. Model identifiers must be entered by the user and verified with the provider. Do not assume a free quota or supported language pair.

## Compatibility and safety boundary

`KyoGameTranslator.plist` deliberately contains the placeholder `com.example.bluearchive`, not a verified Blue Archive bundle ID. Do not enable it in a game process until the exact bundle identifier and per-version compatibility are validated on a test device.

The tweak entry point is inert: it performs no hooks, process inspection, memory access, game modifications, network interception or anti-cheat bypass. Dialogue Replacement remains denied by the Blue Archive adapter until a real compatibility record exists.

## Not implemented / not verified

- In-game UI presentation coordinator and actual Floating Panel window injection.
- Actual text capture from Blue Archive and OCR engine.
- Offline translation model.
- Provider capability discovery, quota-aware policy and automated connection testing.
- Active profile selection UI, full profile routing preferences and persistent translation cache/glossary/context history.
- Runtime testing on a jailbroken iPhone.
- Compatibility matrix for any Blue Archive release.

A successful Theos build confirms compilation and package creation only. It does not confirm tweak injection, app compatibility, translation correctness or safe runtime behavior.
