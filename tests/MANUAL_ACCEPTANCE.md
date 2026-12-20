# Manual acceptance checklist — V1 scaffold

This checklist is for a test device/build only. It does not claim the app/game integration has passed.

## API Manager

- [ ] Select “Test connection” for a saved provider account; verify a consent alert appears before any network request.
- [ ] Confirm the test request sends only the fixed phrase “Hello” with source language `en` and target language `vi`; no game dialogue or screenshot is sent.
- [ ] Cancel the consent alert; verify no provider request is sent.
- [ ] Confirm the request; verify a successful provider response is reported without displaying or logging the API key.
- [ ] Use an invalid credential; verify the provider error is reported and the key remains hidden.
- [ ] Verify the confirmation warns that the request may consume provider quota or incur a charge.

- [ ] Add one OpenAI credential with a model identifier supplied by the account owner.
- [ ] Add one Gemini credential with a model identifier supplied by the account owner.
- [ ] Add DeepL (the adapter uses an internal `default` model label) and Custom HTTPS credentials only when the corresponding account/endpoint is available.
- [ ] Verify the API key is stored in Keychain and never appears in NSUserDefaults, repository files, app logs or build artifacts.
- [ ] Edit a connection without entering a replacement key; verify the existing key remains usable.
- [ ] Edit a connection with a replacement key; verify the new key is used.
- [ ] Create Quick and AI Context profiles that reference the same credential; verify deleting one profile does not delete the credential.
- [ ] Choose the active profile for each role and verify routing uses only that selected profile.
- [ ] Delete a connection; verify dependent profiles are removed and its Keychain item is deleted.
- [ ] Use a Custom endpoint with HTTP instead of HTTPS; verify it is rejected.
- [ ] Use an invalid credential; verify the error is shown without displaying the key.

## Translation Studio

- [ ] Submit non-empty source text with a supported target language using Quick.
- [ ] Submit the same source text using AI Context.
- [ ] Run Hybrid with OpenAI/Gemini/compatible Custom as the AI Context profile and verify the Quick result appears before a refinement that includes the original text and Quick draft.
- [ ] Run Hybrid with DeepL as the AI Context profile; verify the Quick result is retained and contextual refinement is reported as unsupported.
- [ ] Remove the active AI Context profile and run Hybrid; verify the Quick result remains visible and the refinement status is reported.
- [ ] Use invalid input and text longer than 20,000 characters; verify validation occurs before sending.
- [ ] Use an unsupported provider/model/language pair; verify a readable error is returned.
- [ ] Verify the app stays responsive during network waits and timeout errors.
- [ ] Verify Copy translation copies only the translated text.
- [ ] Verify no source text, translation, prompt or screenshot is persisted by default.

## OCR and floating overlay

- [ ] Open Translation Studio, choose “Import image / screenshot for OCR”, select a text-containing image with the iOS photo picker, and verify the picker can be cancelled without starting OCR.
- [ ] Verify recognized text is copied into Source Text, the result appears in Translation, and low OCR confidence is clearly flagged for review.
- [ ] Verify the selected image is processed in memory and is not saved or re-shared by the tweak.

- [ ] Supply a user-selected or explicitly acquired image to the Vision OCR adapter; verify recognized text, confidence and normalized bounding boxes.
- [ ] Test supported preferred languages on iOS 15+ and verify the adapter remains usable on the rootful iOS 14 deployment target without the language-capability query.
- [ ] Verify OCR runs off the main thread and completion returns on the main thread.
- [ ] Verify no image or recognized game text is written to disk by the OCR adapter.
- [ ] Attach the overlay coordinator only to a host window explicitly supplied by a verified adapter.
- [ ] Verify the panel can be dragged by its header, resized by pinch, collapsed/expanded, hidden and reopened using the K bubble.
- [ ] Verify the overlay does not make itself the key window and that game controls remain usable outside the panel.
- [ ] Test orientation changes, safe-area bounds, long translations and panel placement on a dedicated test device.
- [ ] Do not enable in-game attachment until the actual Blue Archive bundle identifier and game-version compatibility are verified.

## Offline and game compatibility

- [ ] Confirm Offline is shown as unavailable until a real on-device translation model is integrated.
- [ ] Confirm OCR is not presented as translation.
- [ ] Confirm the Blue Archive bundle filter remains a placeholder until the actual bundle identifier is verified.
- [ ] Confirm Dialogue Replacement stays disabled until a game-version compatibility record is approved.
- [ ] Confirm the tweak entry point remains inert in this scaffold.

## Release evidence

Record device, iOS version, jailbreak/bootstrap, provider/model, language pair, build commit, package scheme, result and any error. Never attach real API keys or sensitive game/account data to test reports.
