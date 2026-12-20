# Kyo Game Translator tests

This directory is reserved for automated tests. No automated test target is wired yet.

Before enabling an implementation, add tests for:

- TranslationPipeline input validation, provider errors, empty responses and main-thread completion.
- CredentialVault save/read/update/delete behavior and secret redaction.
- ConnectionProfile validation and role assignment.
- Floating panel text switching and empty-original behavior.
- Blue Archive adapter fail-closed behavior for unknown bundle IDs and unverified game versions.

Compatibility tests must record device model, iOS version, jailbreak/bootstrap, game version, adapter version, capture method and observed result. Do not mark a game version supported without evidence from a real test.


## Automated CI guard tests

Run `python3 tests/source_contract_tests.py` locally or through GitHub Actions. The standard-library tests guard source-level invariants for Keychain operations, secret separation, provider request/response contracts, Quick/AI Context/Hybrid routing, and the consent-gated connection-test request.

These are **source-contract regression tests**, not live provider integration tests. They make no network requests and do not prove iOS Keychain behavior, jailbroken-device UI behavior, or Blue Archive compatibility. Those still require manual runtime acceptance.


## Native CI tests

GitHub Actions also compiles and runs `tests/native/KGTNativeTests.m` on the macOS runner. A custom `NSURLProtocol` tests provider headers, JSON bodies, response parsing and HTTP error handling without contacting real providers. The test executable also exercises the translation pipeline and Quick/AI Context profile-role persistence.

The test vault returns a dummy CI-only credential. It does **not** test iOS Keychain persistence; Keychain CRUD remains a source-contract check plus a required on-device acceptance test. No real API keys or provider quota are used.
