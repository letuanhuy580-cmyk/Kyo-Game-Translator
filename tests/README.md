# Kyo Game Translator tests

This directory is reserved for automated tests. No automated test target is wired yet.

Before enabling an implementation, add tests for:

- TranslationPipeline input validation, provider errors, empty responses and main-thread completion.
- CredentialVault save/read/update/delete behavior and secret redaction.
- ConnectionProfile validation and role assignment.
- Floating panel text switching and empty-original behavior.
- Blue Archive adapter fail-closed behavior for unknown bundle IDs and unverified game versions.

Compatibility tests must record device model, iOS version, jailbreak/bootstrap, game version, adapter version, capture method and observed result. Do not mark a game version supported without evidence from a real test.
