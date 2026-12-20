# Development notes

## Branch and build

Development takes place on the development branch; the product and technical baseline remains on main.

Requirements: macOS, Xcode command line tools, Theos, supported iOS SDK, ldid, xz and Debian packaging tools.

Rootful build:
```sh
make clean package FINALPACKAGE=1
```

Rootless build:
```sh
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
```

GitHub Actions builds both schemes. The artifact contains rootful and rootless Debian packages and standalone tweak libraries.

## Implemented scaffold modules

- Theos tweak target and PreferenceLoader bundle target.
- PreferenceLoader registers Kyo Game Translator in iOS Settings.
- Settings root page opens Translation Studio and Engine / API Manager.
- Provider-neutral asynchronous translation pipeline and Quick / AI Context / Hybrid routing.
- HTTP provider adapter for OpenAI Chat Completions, Gemini generateContent, DeepL translate and the documented Custom JSON response shape.
- Keychain credential vault; provider account metadata and connection profiles are stored separately from secrets.
- API Manager supports multiple credentials, edit, delete, Quick and AI Context profiles, and explicit active profile selection.
- API Manager includes a confirm-before-send connection test using a fixed `Hello` → Vietnamese request; the confirmation warns that provider quota or billing may be used.
- Translation Studio supports manual text tests using Quick, AI Context and two-stage Hybrid routing.
- Translation Studio can import a user-selected image through PHPicker and send it through the in-memory Vision OCR → translation coordinator.
- Premium Glass floating panel view with drag, collapse, hide/reopen and pinch-to-resize controls.
- Overlay coordinator that attaches to an explicitly supplied host `UIWindow`; it does not search for or inject into other processes.
- Apple Vision OCR adapter for caller-supplied `UIImage` buffers; returns recognized text, confidence and normalized bounding boxes without persisting images.
- Blue Archive adapter fails closed while no game-version compatibility record has been verified.

## Provider request contract

- OpenAI: Chat Completions endpoint; model identifier supplied by the account owner.
- Gemini: generateContent endpoint; API key uses the x-goog-api-key header.
- DeepL: API Free endpoint by default; custom HTTPS endpoint may be supplied for another plan/region. The internal default model label is not sent as a DeepL model field.
- Custom: HTTPS POST JSON with model, text, source_language, target_language and mode; Hybrid refinement also includes quick_translation. Response may return translated_text or translation, also under data.
- Offline is unavailable until a genuine local translation model/runtime is integrated.

Provider capability discovery and quota/usage reporting are not implemented yet. The API Manager has a manual connection-test action, but it still requires live provider and device verification. Model identifiers and language support must be checked with the provider. DeepL handles normal translation but does not support contextual refinement in Hybrid; the Quick result is retained and refinement is reported as unavailable.

## Compatibility and safety boundary

The tweak filter deliberately contains the placeholder bundle identifier com.example.bluearchive, not a verified Blue Archive bundle ID. Do not enable it in a game process until the exact bundle identifier and per-version compatibility are validated on a test device.

The tweak entry point is inert: it performs no hooks, process inspection, memory access, game modifications, network interception or anti-cheat bypass. Dialogue Replacement remains denied by the Blue Archive adapter until a real compatibility record exists.

## Not implemented / not verified

- Runtime access to the Preference Bundle has not been tested on a jailbroken device.
- Blue Archive adapter is not yet providing a host window to the overlay coordinator; in-game overlay runtime has not been verified.
- Automatic screen/text acquisition from Blue Archive. The Vision OCR engine is implemented for caller-selected images via Translation Studio, but no game screenshot/capture source is wired.
- Offline translation model.
- Provider capability discovery, quota-aware policy and full runtime unit/integration tests. CI source-contract tests are present but do not replace live tests.
- Live verification of the new provider connection-test action using user-owned credentials.
- Persistent translation cache/glossary/context history.
- Active provider integration testing with real user-owned credentials.
- Compatibility matrix for any Blue Archive release.

The OCR and overlay modules still require a successful CI build and on-device verification. A successful Theos build confirms compilation and package creation only. It does not confirm PreferenceLoader UI loading, tweak injection, app compatibility, translation correctness or safe runtime behavior.
