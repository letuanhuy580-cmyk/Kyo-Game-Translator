# Manual acceptance checklist — V1 scaffold

This checklist is for a test device/build only. It does not claim the app/game integration has passed.

## Main translation screen

- [ ] App opens directly to the Dịch nhanh screen in Vietnamese.
- [ ] Source box accepts typed or pasted text.
- [ ] Dịch ngay sends the text to the active Quick profile with target language vi.
- [ ] A successful result appears in the translation box and Copy translation copies only that result.
- [ ] Hiển thị nổi shows the original and translation in the floating panel inside the Demo Host app's own window.
- [ ] The panel can be dragged, pinched to resize, collapsed, hidden and reopened.
- [ ] Each live frame has a dedicated grip: press and hold, then drag to move quickly; corner handles continue to resize.
- [ ] When no Quick profile exists, the UI clearly tells the user to open Cài API.
- [ ] Verify no source text, translation, prompt or screenshot is persisted by default.

## API Manager

- [ ] Select OpenAI, Gemini or DeepL and verify the guided official key/help page is available.
- [ ] After returning from the provider page, verify the app opens the matching credential form.
- [ ] OpenAI and Gemini forms explain that an exact Model ID is required; DeepL does not require one in this build.
- [ ] Custom HTTPS API requires a valid HTTPS endpoint and Model ID.
- [ ] Save a credential and verify Kyo automatically creates and selects a Quick → Vietnamese profile.
- [ ] Edit a legacy account with no enabled Quick profile and verify Kyo recreates one.
- [ ] Switch to AI Context without an AI Context profile and verify the active Quick profile is used as a fallback rather than returning an empty result.
- [ ] Verify the API Manager has a Đóng button that returns to the prior screen or dismisses the full-screen manager.
- [ ] Confirm API keys are stored in Keychain and never appear in NSUserDefaults, repository files, app logs or build artifacts.
- [ ] Edit a connection without entering a replacement key; verify the existing key remains usable.
- [ ] Edit a connection with a replacement key; verify the new key is used.
- [ ] Test connection only after the explicit confirmation; verify it sends only the fixed phrase Hello with target language vi.
- [ ] Verify the confirmation warns that the request may consume provider quota or incur a charge.
- [ ] Delete a connection; verify dependent profiles are removed and its Keychain item is deleted.

## Optional OCR and floating overlay

- [ ] Open Chọn ảnh để lấy chữ, select a text-containing image with the iOS photo picker, and verify cancelling does not start OCR.
- [ ] Verify recognized text fills the source box and the result is translated into Vietnamese.
- [ ] Verify low OCR confidence is clearly flagged for review.
- [ ] Verify the selected image is processed in memory and is not saved or re-shared by the app.
- [ ] Verify the overlay in the IPA is attached only to the Demo Host app's own window.
- [ ] Do not claim or test live Blue Archive text acquisition with this standalone IPA.

## Game compatibility

- [ ] Confirm Offline is shown as unavailable until a real on-device translation model is integrated.
- [ ] Confirm OCR is not presented as translation.
- [ ] Confirm the jailbreak bundle filter targets `com.nexon.bluearchive`.
- [ ] Confirm the tweak attaches only to Blue Archive and does not launch its overlay in unrelated apps.
- [ ] In Blue Archive, verify the scan and translation frames appear and can be resized from both corner handles.
- [ ] Verify locking hides editing controls without blocking game taps; verify unlocking restores editing.
- [ ] Verify only toolbar buttons, move/resize grips and an open Kyo modal consume touches; blank overlay space passes taps to the game.
- [ ] Open the Menu and copy the diagnostic log; verify it contains no API key, recognized text or request body.
- [ ] Verify the Menu shows OCR status, latest recognized text, latest translation and provider error state.
- [ ] Verify portrait/landscape changes keep the overlay aligned with the game window.
- [ ] Verify actual game dialogue is visible to OCR. A successful dylib load alone is not sufficient, especially for GPU-rendered scenes.
- [ ] Confirm Dialogue Replacement stays disabled until a game-version compatibility record is approved.

## Release evidence

Record device, iOS version, jailbreak/bootstrap, provider/model, language pair, build commit, package scheme, result and any error. Never attach real API keys or sensitive game/account data to test reports.
