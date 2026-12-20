# Development notes

## Branch and build

Development takes place on dev/theos-scaffold; the product and technical baseline remains on main.

Requirements: macOS, Xcode command line tools, Theos, supported iOS SDK, ldid, xz and Debian packaging tools.

Rootful build:
    make clean package FINALPACKAGE=1

Rootless build:
    make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless

GitHub Actions builds both tweak schemes and a standalone arm64 Demo Host IPA. Tweak packages and demo IPA are uploaded as separate artifacts.

## Simple user flow

- Demo Host launches directly into a Vietnamese Quick Translation screen.
- User pastes/types a text string and taps Dịch ngay; the target is fixed to vi.
- User can copy the result or show it in the floating panel attached to the demo app's own window.
- Photo-picker OCR remains optional for extracting text from an image.
- The panel in the standalone IPA is a UI preview only. There is no live game screen capture or cross-app overlay.

## Provider setup

- API Manager offers guided official key/help pages for OpenAI, Google Gemini and DeepL.
- The account owner enters the API key inside the app; the key is stored in Keychain, never in the repository.
- OpenAI and Gemini also require the exact Model ID supplied by the provider/account. DeepL uses its built-in API Free endpoint and does not require a Model ID in this build. Custom APIs require an HTTPS endpoint and Model ID.
- A saved credential automatically creates and activates a Quick profile for Vietnamese translation. AI Context profiles remain optional advanced configuration.
- API requests may consume provider quota or incur charges. Follow provider age and account terms; have a parent/guardian manage any account or billing where required.

## Implemented scaffold modules

- Theos tweak target and PreferenceLoader bundle target.
- PreferenceLoader registers Kyo Game Translator in iOS Settings.
- Provider-neutral asynchronous translation pipeline and Quick / AI Context / Hybrid routing.
- HTTP provider adapter for OpenAI Chat Completions, Gemini generateContent, DeepL translate and the documented Custom JSON response shape.
- Keychain credential vault; provider account metadata and connection profiles are stored separately from secrets.
- API Manager supports multiple credentials, editing, deletion, Quick and AI Context profiles, guided key setup and explicit connection tests.
- Simplified Vietnamese translation UI and optional PHPicker → Vision OCR → translation.
- Premium Glass floating panel view with drag, collapse, hide/reopen and pinch-to-resize controls.
- Overlay coordinator attaches only to an explicitly supplied host UIWindow; it does not search for or inject into other processes.
- Blue Archive adapter fails closed while no game-version compatibility record has been verified.

## Provider request contract

- OpenAI: Chat Completions endpoint; exact model identifier supplied by provider/account.
- Gemini: generateContent endpoint; API key uses the x-goog-api-key header.
- DeepL: API Free endpoint by default; custom HTTPS endpoint may be supplied for another plan/region. The internal default model label is not sent as a DeepL model field.
- Custom: HTTPS POST JSON with model, text, source_language, target_language and mode; Hybrid refinement also includes quick_translation.
- Offline is unavailable until a genuine local translation model/runtime is integrated.

Provider capability discovery and quota/usage reporting are not implemented. Model identifiers and language support must be checked with the provider.

## Compatibility and safety boundary

The tweak filter deliberately contains the placeholder com.example.bluearchive, not a verified Blue Archive bundle ID. Do not enable it in a game process until the exact bundle identifier and per-version compatibility are validated on a test device.

The tweak entry point is inert: it performs no hooks, process inspection, memory access, game modifications, network interception or anti-cheat bypass. Dialogue Replacement remains disabled until a real compatibility record exists.

## Not implemented / not verified

- Runtime access to the Preference Bundle has not been tested on a jailbroken device.
- Blue Archive adapter is not providing a host window to the overlay coordinator; in-game overlay runtime has not been verified.
- Automatic screen/text acquisition from Blue Archive.
- Offline translation model.
- Provider model discovery, quota-aware policy, persistent translation cache/glossary/context history.
- Live verification of provider connections using user-managed credentials.
- Compatibility matrix for any Blue Archive release.

A successful Theos build confirms compilation and package creation only. It does not confirm PreferenceLoader UI loading, tweak injection, app compatibility, translation correctness or safe runtime behavior.
