# Development notes

## Current branch

Development takes place on `dev/theos-scaffold`. The product/technical specification baseline remains on `main`.

## Build requirements

- macOS with Xcode command line tooling.
- Theos installed and available through the `THEOS` environment variable.
- An iOS SDK supported by the installed Theos toolchain.
- `ldid`, `xz` and Debian packaging tools.

## Build

Rootful:

```sh
make clean package FINALPACKAGE=1
```

Rootless:

```sh
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
```

Run `make clean` when switching between package schemes. Theos places package outputs in `packages/`.

## Important: game filter is intentionally inert

`KyoGameTranslator.plist` currently contains the placeholder bundle identifier `com.example.bluearchive`. This is not claimed to be Blue Archive's real bundle ID. Do not replace it or install the package into a game process until the exact app identifier and per-version compatibility have been checked on the intended device.

The current tweak entry point performs no hooks, memory access, game modifications, network interception or anti-cheat bypass. The Blue Archive adapter always denies Dialogue Replacement because no compatibility record has been verified.

## Current implementation status

Implemented as an initial code scaffold:
- Theos package configuration and filter.
- Inert tweak entry point.
- Provider-neutral asynchronous pipeline interface.
- Keychain credential vault.
- Connection profile model.
- Reusable Premium Glass panel view.
- Initial settings screen.
- Fail-closed Blue Archive adapter placeholder.

Not implemented yet:
- Provider HTTP adapters (OpenAI, Gemini, DeepL, Custom).
- Hybrid routing/refinement and quota-aware UI.
- OCR engine and offline translation model.
- Actual game text capture.
- Drag/resize/window presentation coordinator.
- Game-version compatibility verification.
- Automated test target and runtime validation.

A successful compile only confirms buildability. It does not confirm the tweak loads correctly, that the UI appears in-game, or that any provider/game integration works.
