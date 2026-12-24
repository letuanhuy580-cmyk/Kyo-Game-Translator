#!/usr/bin/env python3
"""Source-contract regression tests. No network calls or third-party dependencies."""
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]

def source(path):
    p = ROOT / path
    if not p.is_file():
        raise AssertionError(f"Required source file is missing: {path}")
    return p.read_text(encoding="utf-8")

class KeychainContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.vault = source("src/APIManager/KGTCredentialVault.m")
        cls.account = source("src/APIManager/KGTProviderAccount.m")
        cls.accounts = source("src/APIManager/KGTProviderAccountStore.m")
        cls.profiles = source("src/APIManager/KGTConnectionProfileStore.m")

    def test_keychain_crud_uses_security_framework(self):
        self.assertIn("#import <Security/Security.h>", self.vault)
        for call in ("SecItemAdd(", "SecItemUpdate(", "SecItemCopyMatching(", "SecItemDelete("):
            with self.subTest(call=call):
                self.assertIn(call, self.vault)

    def test_keychain_item_is_device_only(self):
        self.assertIn("kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly", self.vault)

    def test_provider_metadata_does_not_serialize_secret(self):
        start = self.account.index("- (NSDictionary<NSString *,id> *)propertyListRepresentation")
        end = self.account.index("- (instancetype)initWithPropertyListRepresentation", start)
        serialized = self.account[start:end]
        self.assertIn('"credentialIdentifier"', serialized)
        self.assertIn('"providerIdentifier"', serialized)
        self.assertNotRegex(serialized, re.compile(r'"(?:apiKey|api_key|secret|token)"', re.I))

    def test_account_and_profile_stores_do_not_read_secret_values(self):
        for name, text in (("accounts", self.accounts), ("profiles", self.profiles)):
            with self.subTest(store=name):
                self.assertNotRegex(text, re.compile(r'apiKey|api_key|Authorization', re.I))
        self.assertIn("propertyListRepresentation", self.accounts)
        self.assertIn("credentialIdentifier", self.profiles)

class ProviderContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.provider = source("src/Providers/KGTHTTPTranslationProvider.m")

    def test_all_provider_adapters_are_declared(self):
        for provider in ("openai", "gemini", "deepl", "custom", "offline"):
            with self.subTest(provider=provider):
                self.assertIn(f'@"{provider}"', self.provider)

    def test_builtin_endpoints_and_https_validation(self):
        for endpoint in (
            "https://api.openai.com/v1/responses",
            "https://generativelanguage.googleapis.com",
            "https://api-free.deepl.com/v2/translate",
        ):
            with self.subTest(endpoint=endpoint):
                self.assertIn(endpoint, self.provider)
        self.assertIn('components.scheme.lowercaseString isEqualToString:@"https"', self.provider)

    def test_provider_specific_auth_headers(self):
        for value in ("Authorization", "x-goog-api-key", "DeepL-Auth-Key"):
            with self.subTest(value=value):
                self.assertIn(value, self.provider)

    def test_custom_provider_request_contract(self):
        for field in ('@"model"', '@"text"', '@"source_language"', '@"target_language"', '@"mode"', '@"quick_translation"'):
            with self.subTest(field=field):
                self.assertIn(field, self.provider)

    def test_response_parsers_cover_provider_shapes(self):
        for key in ('@"output"', '@"output_text"', '@"choices"', '@"candidates"', '@"translations"', '@"translated_text"', '@"translation"'):
            with self.subTest(key=key):
                self.assertIn(key, self.provider)

    def test_network_timeouts_and_ephemeral_session(self):
        self.assertIn("timeoutIntervalForRequest = 45.0", self.provider)
        self.assertIn("timeoutIntervalForResource = 60.0", self.provider)
        self.assertIn("configuration.URLCache = nil", self.provider)
        self.assertIn("NSURLSessionConfiguration ephemeralSessionConfiguration", self.provider)

    def test_provider_is_retained_until_urlsession_completion(self):
        self.assertIn("KGTHTTPTranslationProvider *retainedProvider = self", self.provider)
        self.assertIn("KGTHTTPTranslationProvider *strongSelf = retainedProvider", self.provider)
        callback = self.provider[self.provider.index("KGTHTTPTranslationProvider *retainedProvider = self"):]
        self.assertNotIn("__weak typeof(self) weakSelf", callback)
        self.assertNotIn("code:NSURLErrorCancelled", callback)

    def test_provider_is_retained_until_urlsession_completion(self):
        self.assertIn("KGTHTTPTranslationProvider *retainedProvider = self", self.provider)
        self.assertIn("KGTHTTPTranslationProvider *strongSelf = retainedProvider", self.provider)
        callback = self.provider[self.provider.index("KGTHTTPTranslationProvider *retainedProvider = self"):]
        self.assertNotIn("__weak typeof(self) weakSelf", callback)
        self.assertNotIn("code:NSURLErrorCancelled", callback)

class RoutingContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.service = source("src/Core/KGTTranslationService.m")
        cls.pipeline = source("src/Core/KGTTranslationPipeline.m")

    def test_quick_and_ai_context_map_to_separate_roles(self):
        self.assertIn("KGTConnectionProfileRoleQuick", self.service)
        self.assertIn("KGTConnectionProfileRoleAIContext", self.service)

    def test_hybrid_runs_quick_before_ai_refinement(self):
        hybrid = self.service[self.service.index("- (void)translateHybridText:"):]
        quick_provider = hybrid.index("KGTConnectionProfileRoleQuick")
        quick_result = hybrid.index("deliverText:quickText final:NO")
        ai_provider = hybrid.index("KGTConnectionProfileRoleAIContext")
        refinement = hybrid.index("refineText:text")
        self.assertLess(quick_provider, quick_result)
        self.assertLess(quick_result, ai_provider)
        self.assertLess(ai_provider, refinement)

    def test_hybrid_retains_quick_result_if_refinement_fails(self):
        hybrid = self.service[self.service.index("- (void)translateHybridText:"):]
        failure = hybrid.index("if (annotatedRefineError || refinedText.length == 0)")
        retained = hybrid.index("deliverText:quickText final:YES error:annotatedRefineError", failure)
        self.assertGreater(retained, failure)

    def test_provider_account_profile_mismatch_is_rejected(self):
        self.assertIn("account.isEnabled", self.service)
        self.assertIn("profile.providerIdentifier", self.service)
        self.assertIn("profile.modelIdentifier", self.service)

    def test_invalid_and_oversized_translation_input_is_rejected(self):
        self.assertIn("normalizedText.length == 0", self.pipeline)
        self.assertIn("normalizedTarget.length == 0", self.pipeline)
        self.assertIn("normalizedText.length > 20000", self.pipeline)

    def test_pipeline_completes_on_main_queue(self):
        self.assertIn("dispatch_get_main_queue()", self.pipeline)

class OCRContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.ocr = source("src/Capture/KGTVisionOCRAdapter.m")
        cls.ocr_header = source("src/Capture/KGTVisionOCRAdapter.h")
        cls.result = source("src/Capture/KGTRecognizedText.m")

    def test_uses_vision_text_recognition(self):
        self.assertIn("VNRecognizeTextRequest", self.ocr)
        self.assertIn("VNRequestTextRecognitionLevelAccurate", self.ocr)
        self.assertIn("@available(iOS 15.0, *)", self.ocr)
        self.assertIn("VNRecognizedTextObservation", self.ocr)
        self.assertIn("VNImageRequestHandler", self.ocr)

    def test_returns_confidence_and_normalized_bounds(self):
        self.assertIn("candidate.confidence", self.ocr)
        self.assertIn("observation.boundingBox", self.ocr)
        self.assertIn("normalizedBoundingBox", self.result)

    def test_recognition_is_background_and_completion_is_main_thread(self):
        self.assertIn("dispatch_async(self.recognitionQueue", self.ocr)
        self.assertIn("dispatch_get_main_queue()", self.ocr)

    def test_ocr_adapter_does_not_persist_supplied_images(self):
        for forbidden in ("writeToFile:", "UIImagePNGRepresentation", "UIImageJPEGRepresentation", "NSFileManager"):
            with self.subTest(api=forbidden):
                self.assertNotIn(forbidden, self.ocr)

    def test_ocr_does_not_claim_to_capture_the_game_screen(self):
        self.assertIn("image supplied by the caller", self.ocr_header)


class ImageTranslationCoordinatorTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.header = source("src/Capture/KGTImageTranslationCoordinator.h")
        cls.impl = source("src/Capture/KGTImageTranslationCoordinator.m")

    def test_ocr_output_is_sorted_by_reading_order(self):
        self.assertIn("readingOrderForResults", self.impl)
        self.assertIn("CGRectGetMidY", self.impl)
        self.assertIn("CGRectGetMinX", self.impl)

    def test_low_confidence_is_flagged_before_provider_call(self):
        low = self.impl.index("averageConfidence < KGTImageOCRMinimumConfidence")
        provider = self.impl.index("[self.translationService translateText:")
        self.assertLess(low, provider)
        self.assertIn("needsReview", self.impl)

    def test_pipeline_connects_ocr_to_translation_modes(self):
        self.assertIn("KGTVisionOCRAdapter", self.impl)
        self.assertIn("KGTTranslationService", self.impl)
        self.assertIn("mode:(KGTTranslationMode)mode", self.header)

    def test_hybrid_update_contract_exposes_final_state(self):
        self.assertIn("BOOL isFinal", self.header)
        self.assertIn("completion:^(NSString * _Nullable translatedText", self.impl)


class OverlayContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.panel_h = source("src/UI/KGTFloatingPanelView.h")
        cls.panel_m = source("src/UI/KGTFloatingPanelView.m")
        cls.coordinator = source("src/Presentation/KGTOverlayCoordinator.m")

    def test_panel_supports_drag_collapse_and_hide(self):
        self.assertIn("dragHandleView", self.panel_h)
        self.assertIn("setCollapsed:", self.panel_h)
        self.assertIn("toggleCollapsed", self.panel_m)
        self.assertIn("requestHide", self.panel_m)

    def test_overlay_requires_explicit_host_window_and_uses_same_scene(self):
        self.assertIn("attachToHostWindow:(UIWindow *)hostWindow", self.coordinator)
        self.assertIn("initWithWindowScene:hostWindow.windowScene", self.coordinator)
        self.assertIn("hostWindow.windowLevel+1.0", self.coordinator)

    def test_overlay_supports_drag_resize_and_reopen(self):
        for expected in ("UIPanGestureRecognizer", "UIPinchGestureRecognizer",
                         "handlePanelPan:", "handlePanelPinch:", "reopenButton",
                         "setPanelVisible:"):
            with self.subTest(expected=expected):
                self.assertIn(expected, self.coordinator)

    def test_overlay_does_not_steal_key_window(self):
        self.assertNotIn("makeKeyAndVisible", self.coordinator)

    def test_overlay_passes_touches_through_outside_controls(self):
        self.assertIn("KGTPassthroughView", self.coordinator)
        self.assertIn("return hitView == self ? nil : hitView", self.coordinator)


    def test_overlay_connects_caller_image_to_ocr_translation_and_panel(self):
        header = source("src/Presentation/KGTOverlayCoordinator.h")
        self.assertIn("translateImage:(UIImage *)image", header)
        self.assertIn("KGTImageTranslationCoordinator", self.coordinator)
        self.assertIn("translateImage:image", self.coordinator)
        self.assertIn("setTranslatedText:displayText originalText:recognizedText", self.coordinator)

    def test_overlay_does_not_create_its_own_screen_capture(self):
        for forbidden in ("RPScreenRecorder", "UIScreen.mainScreen.snapshotView", "CGWindowListCreateImage"):
            with self.subTest(api=forbidden):
                self.assertNotIn(forbidden, self.coordinator)



class ImageImportUITests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.ui = source("src/UI/KGTTranslateViewController.m")
        cls.makefile = source("Makefile")

    def test_image_import_uses_system_photo_picker(self):
        self.assertIn("PHPickerViewController", self.ui)
        self.assertIn("PHPickerFilter.imagesFilter", self.ui)
        self.assertIn("loadObjectOfClass:UIImage.class", self.ui)

    def test_image_import_routes_to_ocr_translation_coordinator(self):
        self.assertIn("KGTImageTranslationCoordinator", self.ui)
        self.assertIn("translateImage:image", self.ui)
        self.assertIn("averageOCRConfidence", self.ui)
        self.assertIn("needsReview", self.ui)

    def test_photo_picker_does_not_save_the_selected_image(self):
        self.assertNotIn("UIImageWriteToSavedPhotosAlbum", self.ui)
        self.assertNotIn("writeToFile:", self.ui)

    def test_photos_vision_and_safari_frameworks_are_linked_for_both_targets(self):
        self.assertIn("KyoGameTranslator_FRAMEWORKS = Foundation UIKit Security Vision PhotosUI SafariServices", self.makefile)
        self.assertIn("KyoGameTranslatorPrefs_FRAMEWORKS = Foundation UIKit Security Vision PhotosUI SafariServices", self.makefile)
        self.assertIn("src/UI/KGTFloatingPanelView.m", self.makefile)
        self.assertIn("src/Presentation/KGTOverlayCoordinator.m", self.makefile)

    def test_ocr_coordinator_sources_are_compiled_into_preferences_bundle(self):
        for path in (
            "src/Capture/KGTRecognizedText.m",
            "src/Capture/KGTVisionOCRAdapter.m",
            "src/Capture/KGTImageTranslationCoordinator.m",
        ):
            with self.subTest(path=path):
                self.assertIn(path, self.makefile)

    def test_live_ocr_uses_automatic_language_and_stabilizes_text(self):
        runtime = source("src/Runtime/KGTLiveGameRuntime.m")
        self.assertIn("automaticallyDetectsLanguage = YES", source("src/Capture/KGTVisionOCRAdapter.m"))
        self.assertIn("item.confidence < 0.30", runtime)
        self.assertIn("lastOCRCandidateNormalized", runtime)
        self.assertIn("ocrCandidateStableCount < 2", runtime)
        self.assertIn("ocr.candidate chars=%lu", runtime)


class DemoHostTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.makefile = source("DemoHost/Makefile")
        cls.delegate = source("DemoHost/KGTDemoHostAppDelegate.m")
        cls.info = source("DemoHost/Resources/Info.plist")
        cls.translator = source("src/UI/KGTTranslateViewController.m")
        cls.manager = source("src/UI/KGTAPIManagerViewController.m")
        cls.workflow = source(".github/workflows/build.yml")

    def test_demo_host_is_a_vietnamese_standalone_ipa(self):
        self.assertIn("PACKAGE_FORMAT = ipa", self.makefile)
        self.assertIn("APPLICATION_NAME = KGTDemoHost", self.makefile)
        self.assertIn("<string>com.kyo.gametranslator.demo</string>", self.info)
        self.assertIn("<string>14.0</string>", self.info)
        self.assertIn("<string>vi</string>", self.info)
        self.assertIn("<string>Kyo Dịch Game</string>", self.info)

    def test_demo_host_opens_directly_to_simple_vietnamese_translation(self):
        self.assertIn("KGTTranslateViewController *home", self.delegate)
        self.assertNotIn("KGTDemoHostHomeViewController", self.delegate)
        self.assertIn('self.title = @"Dịch nhanh"', self.translator)
        self.assertIn("targetLanguage:KGTTargetLanguageVietnamese", self.translator)
        self.assertIn("mode:KGTTranslationModeQuick", self.translator)
        self.assertIn('@"Dịch ngay"', self.translator)
        self.assertIn('@"Hiển thị nổi"', self.translator)

    def test_translation_overlay_is_only_attached_to_the_demo_host_window(self):
        self.assertIn("attachToHostWindow:hostWindow", self.translator)
        self.assertIn("Bản demo chỉ hiển thị bảng dịch nổi bên trong chính ứng dụng", self.translator)
        self.assertIn("attachToHostWindow:(UIWindow *)hostWindow", source("src/Presentation/KGTOverlayCoordinator.h"))

    def test_api_manager_has_a_close_control_for_modal_and_pushed_screens(self):
        self.assertIn('initWithTitle:@"Đóng"', self.manager)
        self.assertIn("closeManager", self.manager)
        self.assertIn("popViewControllerAnimated:YES", self.manager)
        self.assertIn("dismissViewControllerAnimated:YES", self.manager)

    def test_editing_an_old_account_restores_a_missing_quick_profile(self):
        self.assertIn("hasEnabledQuickProfile", self.manager)
        self.assertIn("if (!hasEnabledQuickProfile)", self.manager)
        self.assertIn('suffix:@"quick"', self.manager)

    def test_api_key_setup_is_guided_and_quick_profile_is_automatic(self):
        self.assertIn("SFSafariViewController", self.manager)
        self.assertIn("https://platform.openai.com/api-keys", self.manager)
        self.assertIn("https://aistudio.google.com/app/apikey", self.manager)
        self.assertIn("Tiếp tục nhập key", self.manager)
        self.assertIn("createProfileForAccount:account role:KGTConnectionProfileRoleQuick", self.manager)
        self.assertIn("nhiều API key", self.manager)
        self.assertIn('initWithTitle:@"Thêm API"', self.manager)

    def test_demo_host_stays_outside_the_game_process(self):
        for forbidden in ("%hook", "MSHookFunction", "MSHookMessageEx",
                          "task_for_pid", "mach_vm_read", "dlopen("):
            with self.subTest(forbidden=forbidden):
                self.assertNotIn(forbidden, self.delegate)
                self.assertNotIn(forbidden, self.translator)
        self.assertIn("Chưa đọc trực tiếp màn hình Blue Archive", self.translator)

    def test_jailbreak_workflow_builds_only_rootful_and_rootless_artifacts(self):
        self.assertIn("name: Build rootful package", self.workflow)
        self.assertIn("name: Build rootless package", self.workflow)
        self.assertIn("name: Upload tweak packages", self.workflow)
        self.assertNotIn("Build standalone Demo Host IPA", self.workflow)
        self.assertNotIn("Upload Demo Lab IPA", self.workflow)
        self.assertNotIn("DemoHost/packages", self.workflow)


class ConsentAndCITests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.manager = source("src/UI/KGTAPIManagerViewController.m")
        cls.workflow = source(".github/workflows/build.yml")

    def test_connection_test_requires_explicit_confirmation(self):
        for text in ("Kiểm tra kết nối?", "Gửi yêu cầu thử", "Huỷ",
                     'translateText:@"Hello"', 'sourceLanguage:@"en"',
                     'targetLanguage:@"vi"', "phát sinh phí"):
            with self.subTest(text=text):
                self.assertIn(text, self.manager)

    def test_ci_runs_source_contract_tests(self):
        self.assertIn("python3 tests/source_contract_tests.py", self.workflow)



class LiveGameRuntimeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.runtime = source("src/Runtime/KGTLiveGameRuntime.m")
        cls.menu = source("src/UI/KGTGameMenuViewController.m")
        cls.tweak = source("Tweak.xm")
        cls.makefile = source("Makefile")

    def test_runtime_is_built_and_booted_by_the_tweak(self):
        self.assertIn("src/Runtime/KGTLiveGameRuntime.m", self.makefile)
        self.assertIn("AVFoundation", self.makefile)
        self.assertIn("KGTStartLiveGameTranslator()", self.tweak)
        self.assertIn("void KGTStartLiveGameTranslator(void)", self.runtime)

    def test_scan_and_translation_regions_are_independent_and_four_way_resizable(self):
        self.assertIn("KGTLiveRegionFrameView", self.runtime)
        self.assertIn("KGTLiveTranslationFrameView", self.runtime)
        self.assertIn("self.scanFrame.frame = [self clampedFrame:scanRect]", self.runtime)
        self.assertIn("self.translationFrame.frame = [self clampedFrame:translationRect]", self.runtime)
        self.assertIn("scan.userInteractionEnabled = YES", self.runtime)
        self.assertIn("scan.showsHandles = YES", self.runtime)
        self.assertIn("frameView != self.scanFrame && frameView != self.translationFrame", self.runtime)
        self.assertIn("case 3:", self.runtime)
        self.assertIn("bottom = MAX(top + minHeight, MIN(bounds.size.height, bottom + delta.y));", self.runtime)
        self.assertIn('"bottomLeft"', self.runtime)
        self.assertIn('@"frame.move region=%@', self.runtime)
        self.assertIn('@"frame.resize region=%@', self.runtime)
        self.assertIn("CGRectMake(1, 1, 30, 30)", self.runtime)
        self.assertIn("bottomLeftHandle.frame = CGRectMake(1, MAX(0, self.bounds.size.height - 31)", self.runtime)

    def test_snapshot_does_not_toggle_overlay_visibility(self):
        capture = self.runtime[self.runtime.index("- (UIImage *)snapshotOfHostWindow"):]
        capture = capture[:capture.index("- (UIImage *)cropImage:")]
        self.assertIn("[host drawViewHierarchyInRect:host.bounds afterScreenUpdates:YES]", capture)
        self.assertNotIn("rootView.hidden", capture)
        self.assertNotIn("CATransaction", capture)
        self.assertIn("No overlay visibility changes are needed", capture)

    def test_capture_uses_original_host_window_and_crops_scan_region(self):
        self.assertIn("[host drawViewHierarchyInRect:host.bounds afterScreenUpdates:YES]", self.runtime)
        self.assertIn("cropImage:snapshot toHostRect:sourceRect", self.runtime)
        self.assertIn("[self.scanFrame convertRect:self.scanFrame.bounds toView:self.hostWindow]", self.runtime)
        self.assertIn("recognizeTextInImage:crop", self.runtime)
        self.assertIn("[self.scanFrame convertRect:self.scanFrame.bounds toView:self.hostWindow]", self.runtime)
        self.assertIn("frame.geometry", self.runtime)
        self.assertNotIn("self.rootView.hidden = YES", self.runtime)
        self.assertIn("#import <QuartzCore/QuartzCore.h>", self.runtime)
        self.assertIn("SafariServices QuartzCore", self.makefile)

    def test_translation_runs_only_when_recognized_text_changes(self):
        self.assertIn("isEqualToString:strongSelf.lastRecognizedText", self.runtime)
        self.assertIn("translateChangedText:text", self.runtime)
        self.assertIn('targetLanguage:@"vi"', self.runtime)
        self.assertIn("KGTTranslationModeQuick", self.runtime)
        self.assertIn("policy=latest_after_current", self.runtime)
        self.assertIn("translation.queued", self.runtime)
        self.assertIn("translation.dequeued", self.runtime)
        self.assertIn("activeTranslationRequestSequence", self.runtime)
        self.assertNotIn("[self.translationService cancelPendingTranslations]", self.runtime)

    def test_slow_translation_is_kept_alive_and_latest_stable_text_is_queued(self):
        service = source("src/Core/KGTTranslationService.m")
        provider = source("src/Providers/KGTHTTPTranslationProvider.m")
        self.assertIn("- (NSUInteger)cancelPendingTranslations", service)
        self.assertIn("[provider cancelActiveRequest]", service)
        self.assertIn("- (void)cancelActiveRequest", provider)
        self.assertIn("@property (nonatomic, strong, nullable) NSURLSessionDataTask *activeTask", provider)
        self.assertIn("self.activeTask = task", provider)
        self.assertIn("[task cancel]", provider)
        self.assertIn("if (isFinal && ownsActiveSlot)", self.runtime)
        self.assertIn("NSString *queuedText = [strongSelf.pendingText copy]", self.runtime)

    def test_lock_only_hides_editing_handles_and_toolbar(self):
        self.assertIn("unlockFromBubble", self.runtime)
        self.assertIn("self.scanFrame.hidden = locked", self.runtime)
        self.assertIn("self.toolbar.hidden = locked", self.runtime)
        self.assertNotIn("lockedTouchRegion", self.runtime)
        self.assertNotIn("touchLocked", self.runtime)

    def test_speech_is_not_enabled_and_glass_control_remains_available(self):
        self.assertNotIn("AVSpeechSynthesizer", self.runtime)
        self.assertNotIn("voiceWithLanguage", self.runtime)
        self.assertIn("setGlassLevel:", self.runtime)
        self.assertIn("UIBlurEffectStyleSystemChromeMaterialDark", self.runtime)

    def test_overlay_exposes_menu_api_manager_and_menu_only_ocr_diagnostics(self):
        self.assertIn('action:@selector(openMainMenu)', self.runtime)
        self.assertIn('KGTAPIManagerViewController', self.runtime)
        self.assertIn('setOCRStatus:', self.runtime)
        self.assertIn('recognizedText:(NSString *)text', self.runtime)
        self.assertIn('@"Menu"', self.runtime)
        self.assertIn('Dịch vụ / API và Model', self.menu)
        self.assertIn('VĂN BẢN NHẬN DIỆN GẦN NHẤT', self.menu)
        self.assertIn('OCR diagnostics belong in the Menu', self.runtime)
        self.assertIn('Quét lại ngay', self.menu)

    def test_overlay_root_controller_follows_host_orientation(self):
        self.assertIn('KGTOverlayRootViewController', self.runtime)
        self.assertIn('hostController.supportedInterfaceOrientations', self.runtime)
        self.assertIn('return YES;', self.runtime)
        self.assertIn('preferredInterfaceOrientationForPresentation', self.runtime)
        self.assertIn('layoutHandler(self.view.bounds.size)', self.runtime)
        self.assertIn("runtime.rootView.frame = container.bounds", self.runtime)
        self.assertIn("[parentController addChildViewController:rootController]", self.runtime)

    def test_overlay_uses_same_game_view_hierarchy_for_touch_passthrough(self):
        self.assertNotIn("KGTOverlayPassthroughWindow", self.runtime)
        self.assertIn("[parentView addSubview:rootController.view]", self.runtime)
        self.assertIn('[self recordTouchDecision:@"pass-through"', self.runtime)
        self.assertIn("interactiveModalView", self.runtime)
        self.assertIn("KGTMoveHandleView", self.runtime)

    def test_root_only_participates_in_hit_testing_for_interactive_controls(self):
        self.assertIn("- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event", self.runtime)
        self.assertIn("interactiveTargetAtPoint:", self.runtime)
        self.assertIn("point-outside-pass-through", self.runtime)
        self.assertIn("point-inside-interactive", self.runtime)
        self.assertIn("multipleTouchEnabled = YES", self.runtime)

    def test_touch_diagnostics_include_view_chain_window_and_gesture_state(self):
        for expected in ("candidateChain", "rootChain", "cancelsTouchesInView",
                         "delaysTouchesBegan", "overlay.attach.hierarchy",
                         "parentWindowMatch", "rootWindowMatch"):
            with self.subTest(expected=expected):
                self.assertIn(expected, self.runtime)

    def test_touch_passthrough_decisions_are_logged_without_game_text(self):
        self.assertIn('@"overlay.touch.%@ candidate=%@', self.runtime)
        self.assertIn('[self recordTouchDecision:@"pass-through"', self.runtime)
        self.assertIn('[self recordTouchDecision:@"intercept-control"', self.runtime)
        self.assertIn("touchDiagnosticHandler", self.runtime)
        self.assertIn("touchDiagnosticCount >= 40", self.runtime)
        self.assertIn("view class and coordinates", self.runtime)


    def test_runtime_never_creates_its_own_overlay_window(self):
        # A transparent UIWindow returns itself from hitTest when its root view
        # declines a touch, which swallows blank-area taps meant for the game.
        self.assertNotIn("initWithWindowScene:", self.runtime)
        self.assertNotRegex(self.runtime, r"\[\[\w*Window alloc\]")

    def test_kyo_touches_do_not_bubble_into_the_game_view(self):
        overlay = self.runtime.split("@implementation KGTLiveOverlayRootView", 1)[1].split("@end", 1)[0]
        for selector in ("touchesBegan", "touchesMoved", "touchesEnded", "touchesCancelled"):
            with self.subTest(selector=selector):
                self.assertIn(f"- (void){selector}:", overlay)
                self.assertNotIn(f"[super {selector}:", overlay)

    def test_touch_probe_is_passive_and_does_not_swizzle(self):
        for expected in ("self.cancelsTouchesInView = NO", "self.delaysTouchesBegan = NO",
                         "self.delaysTouchesEnded = NO", "canPreventGestureRecognizer:",
                         "canBePreventedByGestureRecognizer:", "probe.touch owner=%@"):
            with self.subTest(expected=expected):
                self.assertIn(expected, self.runtime)
        for forbidden in ("method_exchangeImplementations", "method_setImplementation", "sendEvent:"):
            with self.subTest(forbidden=forbidden):
                self.assertNotIn(forbidden, self.runtime)

    def test_modal_api_manager_accepts_table_rows_and_non_control_touches(self):
        self.assertIn('isInsideInteractiveModal:', self.runtime)
        self.assertIn('view == modalRoot || [view isDescendantOfView:modalRoot]', self.runtime)
        self.assertIn('self.rootView.interactiveModalView = navigation.view', self.runtime)

    def test_frames_use_immediate_pan_for_move_and_resize(self):
        self.assertIn("KGTMoveHandleView", self.runtime)
        self.assertIn("installMoveGestureOnHandle:", self.runtime)
        self.assertIn("UIPanGestureRecognizer *pan", self.runtime)
        self.assertIn("maximumNumberOfTouches = 1", self.runtime)
        self.assertIn("handleFrameMove:(UIPanGestureRecognizer *)gesture", self.runtime)
        self.assertIn("[gesture setTranslation:CGPointZero inView:self.rootView]", self.runtime)
        self.assertNotIn("minimumPressDuration = 0.22", self.runtime)
        self.assertIn("self.moveHandle.hidden = !value", self.runtime)

    def test_runtime_exports_privacy_safe_diagnostic_log(self):
        self.assertIn("diagnosticLogText", self.runtime)
        self.assertIn("API keys, OCR text and request bodies are not included", self.runtime)
        self.assertIn("diagnosticsTextHandler", self.menu)
        self.assertIn("exportDiagnostics", self.menu)
        self.assertIn("UIPasteboard.generalPasteboard.string", self.menu)

    def test_runtime_does_not_use_private_capture_or_process_memory_apis(self):
        for forbidden in ("RPScreenRecorder", "CGWindowListCreateImage", "task_for_pid",
                          "mach_vm_read", "mach_vm_write", "MSHookFunction", "dlopen("):
            with self.subTest(forbidden=forbidden):
                self.assertNotIn(forbidden, self.runtime)
                self.assertNotIn(forbidden, self.tweak)

    def test_system_apps_and_demo_host_are_excluded(self):
        self.assertIn('[bundleID hasPrefix:@"com.apple."]', self.runtime)
        self.assertIn('@"com.kyo.gametranslator.demo"', self.runtime)


class ContextAndModelSelectionTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.runtime = source("src/Runtime/KGTLiveGameRuntime.m")
        cls.menu = source("src/UI/KGTGameMenuViewController.m")
        cls.context_ui = source("src/UI/KGTContextPromptViewController.m")
        cls.provider = source("src/Providers/KGTHTTPTranslationProvider.m")
        cls.manager = source("src/UI/KGTAPIManagerViewController.m")
        cls.makefile = source("Makefile")

    def test_ai_context_editor_is_compiled_and_saved(self):
        self.assertIn("src/UI/KGTContextPromptViewController.m", self.makefile)
        self.assertIn('actionButton:@"Ngữ cảnh AI"', self.menu)
        self.assertIn("KGTContextPromptViewController", self.runtime)
        self.assertIn("KGTGameAIContextPrompt", self.context_ui)
        self.assertIn("NSUserDefaults", self.context_ui)

    def test_ai_context_never_falls_back_to_apple_translation(self):
        service = source("src/Core/KGTTranslationService.m")
        self.assertIn("never route AI Context through Apple Translation/DeepL", service)
        self.assertIn('[provider isEqualToString:@"openai"]', service)
        self.assertIn('[provider isEqualToString:@"gemini"]', service)
        self.assertIn('[provider isEqualToString:@"custom"]', service)
        self.assertIn("Apple Translation và DeepL không thay thế được engine AI", service)
        self.assertIn('category:@"configuration_missing"', service)
        self.assertIn('engine:@"ai_context_configuration"', service)
        self.assertNotIn("AI Context is an enhancement", service)
        self.assertNotIn("ensureActiveQuickProfileWithOfflineFallback:error];\\n        }", service)

    def test_missing_quick_profile_bootstraps_local_offline_profile(self):
        service = source("src/Core/KGTTranslationService.m")
        self.assertIn("ensureActiveQuickProfileWithOfflineFallback", service)
        self.assertIn("KGTOfflineProviderIdentifier", service)
        self.assertIn("credentialForIdentifier:candidate.credentialIdentifier", service)
        self.assertIn("[self.accountStore allAccounts]", service)
        self.assertIn("apple-translation-local", service)

    def test_custom_game_context_is_used_only_for_ai_modes(self):
        self.assertIn("KGTGameAIContextPromptKey", self.provider)
        self.assertIn("mode != KGTTranslationModeQuick", self.provider)
        self.assertIn("ADDITIONAL GAME CONTEXT", self.provider)

    def test_builtin_provider_models_are_selectable_without_manual_typing(self):
        self.assertIn("showModelPickerForAccount:", self.manager)
        self.assertIn("defaultModelIdentifierForProvider:", self.manager)
        self.assertIn('@"gemini-3.8-flash"', self.manager)
        self.assertIn('@"gpt-6-luna"', self.manager)
        self.assertIn("Nhập Model ID khác", self.manager)

    def test_custom_provider_keeps_manual_model_id_fallback(self):
        self.assertIn("Model ID của API tuỳ chỉnh", self.manager)
        self.assertIn("isCustom && model.length == 0", self.manager)

    def test_ai_context_profile_is_created_only_for_supported_online_providers(self):
        self.assertIn("KGTProviderSupportsAIContext", self.manager)
        self.assertIn("ensureAIContextProfileForAccount", self.manager)
        self.assertIn("activeProfileIsUsable", self.manager)
        self.assertIn("Không hỗ trợ AI ngữ cảnh (cần OpenAI/Gemini/API tuỳ chỉnh)", self.manager)
        self.assertIn("Apple Translation ngoại tuyến và DeepL không phải engine AI", self.manager)

    def test_missing_ai_profile_has_a_distinct_runtime_status(self):
        self.assertIn('@"configuration_missing": @"chưa cấu hình AI ngữ cảnh"', self.runtime)

    def test_ai_context_recovers_legacy_saved_online_accounts(self):
        service = source("src/Core/KGTTranslationService.m")
        self.assertIn("[self.accountStore allAccounts]", service)
        self.assertIn("accountSupportsAI", service)
        self.assertIn("accountHasCredential", service)
        self.assertIn("ai-auto-%@", service)
        self.assertIn("KGTConnectionProfileRoleAIContext", service)

    def test_api_manager_has_a_dedicated_ai_context_connection_test(self):
        manager = source("src/UI/KGTAPIManagerViewController.m")
        self.assertIn('@"Kiểm tra AI ngữ cảnh"', manager)
        self.assertIn("mode:KGTTranslationModeAIContext", manager)
        self.assertIn("mode:mode", manager)


class DedicatedGameMenuTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.menu_h = source("src/UI/KGTGameMenuViewController.h")
        cls.menu_m = source("src/UI/KGTGameMenuViewController.m")
        cls.runtime = source("src/Runtime/KGTLiveGameRuntime.m")
        cls.makefile = source("Makefile")

    def test_dedicated_menu_is_compiled_and_presented(self):
        self.assertIn("src/UI/KGTGameMenuViewController.m", self.makefile)
        self.assertIn("KGTGameMenuViewController", self.runtime)
        self.assertIn("presentViewController:navigation", self.runtime)
        self.assertIn("KGTGameMenuViewController", self.menu_h)

    def test_ocr_state_and_text_are_visible_only_inside_menu(self):
        self.assertIn("ocrStatusLabel", self.menu_m)
        self.assertIn("recognizedLabel", self.menu_m)
        self.assertIn("translatedLabel", self.menu_m)
        self.assertIn("OCR diagnostics belong in the Menu", self.runtime)
        self.assertNotIn("OCR ·", self.runtime)

    def test_menu_contains_required_controls(self):
        for item in ("Dịch vụ / API và Model", "Ngữ cảnh AI", "Tạm dừng quét",
                     "Tiếp tục quét", "Quét lại ngay", "Đặt lại hai vùng", "Chế độ dịch",
                     "Sao chép log chẩn đoán"):
            with self.subTest(item=item):
                self.assertIn(item, self.menu_m)

    def test_menu_actions_dismiss_before_runtime_work(self):
        self.assertIn("dismissCurrentMenuAndPerform:", self.runtime)
        self.assertIn("openAPIHandler", self.menu_h)
        self.assertIn("openAIContextHandler", self.menu_h)
        self.assertIn("toggleScanningHandler", self.menu_h)

    def test_menu_receives_live_ocr_and_translation_updates(self):
        self.assertIn("updateLiveStateWithScanState:", self.menu_h)
        self.assertIn("self.menuController = menu", self.runtime)
        self.assertIn("[self refreshMenuDiagnostics]", self.runtime)
        self.assertIn("self.ocrStatusLabel.text = self.ocrStatusText", self.menu_m)



class OfflineTranslationContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bridge = source("src/Providers/KGTOfflineTranslationBridge.swift")
        cls.bridge_header = source("src/Providers/KGTOfflineTranslationBridge.h")
        cls.provider = source("src/Providers/KGTHTTPTranslationProvider.m")
        cls.manager = source("src/UI/KGTAPIManagerViewController.m")
        cls.makefile = source("Makefile")

    def test_apple_translation_is_compiled_for_tweak_and_preferences(self):
        self.assertIn("KyoGameTranslator_SWIFT_FILES", self.makefile)
        self.assertIn("KyoGameTranslatorPrefs_SWIFT_FILES", self.makefile)
        self.assertIn("Translation", self.makefile)
        self.assertIn("SwiftUI", self.makefile)
        self.assertIn("NaturalLanguage", self.makefile)

    def test_offline_bridge_uses_on_device_translation_framework(self):
        self.assertIn("import Translation", self.bridge)
        self.assertIn("weak_import", self.bridge_header)
        self.assertIn("KGTOfflineTranslate", self.provider)
        self.assertIn("LanguageAvailability()", self.bridge)
        self.assertIn(".translationTask(source: nil, target: target)", self.bridge)
        self.assertNotIn("preferredStrategy", self.bridge)
        self.assertNotIn("lowLatency", self.bridge)
        self.assertIn("pre-iOS-26.4 SDKs use the", self.bridge)
        self.assertIn("supportedLanguages", self.bridge)
        self.assertIn("languageCode?.identifier", self.bridge)
        self.assertIn("minimalIdentifier", self.bridge)
        self.assertNotIn("requestedTarget.identifier", self.bridge)
        self.assertIn("status(for: text, to: target)", self.bridge)
        self.assertIn("translationTask(source: nil, target: target)", self.bridge)
        self.assertIn("prepareTranslation()", self.bridge)
        self.assertIn("UIHostingController", self.bridge)
        self.assertIn("180_000_000_000", self.bridge)
        self.assertIn("NLLanguageRecognizer", self.bridge)
        self.assertIn("parentController.view.bounds", self.bridge)
        self.assertIn("controller.view.alpha = 1.0", self.bridge)
        self.assertIn("sourceHint", self.bridge)
        self.assertIn('@_cdecl("KGTOfflineTranslate")', self.bridge)

    def test_offline_translation_never_falls_through_to_api_key_or_http(self):
        start = self.provider.index('if ([provider isEqualToString:KGTProviderOffline])')
        end = self.provider.index("NSURL *endpoint", start)
        offline = self.provider[start:end]
        self.assertIn("KGTOfflineTranslate(", offline)
        self.assertNotIn("credentialForIdentifier", offline)
        self.assertNotIn("NSURLRequest", offline)

    def test_supported_missing_language_packs_use_system_download_flow(self):
        self.assertIn("case .installed, .supported", self.bridge)
        self.assertIn("status(for: text, to: target)", self.bridge)
        self.assertIn("translationTask(source: nil, target: target)", self.bridge)
        self.assertIn("prepareTranslation()", self.bridge)
        self.assertIn("unsupported_pair", self.bridge)
        self.assertIn("sourceLanguageHint", self.bridge)
        self.assertIn('@"KGTSourceLanguage"', self.provider)
        self.assertIn('@"KGTTargetLanguage"', self.provider)
        runtime = source("src/Runtime/KGTLiveGameRuntime.m")
        self.assertIn("language_pair=%@->%@", runtime)
        self.assertIn('NSString *languagePair = (sourceHint.length > 0 && targetHint.length > 0)', runtime)
        self.assertIn('NSString *sourceHint = [error.userInfo[@"KGTSourceLanguage"]', runtime)
        self.assertIn('NSString *targetHint = [error.userInfo[@"KGTTargetLanguage"]', runtime)
        self.assertEqual(runtime.count("NSString *sourceHint ="), 1)
        self.assertEqual(runtime.count("NSString *targetHint ="), 1)
        self.assertEqual(runtime.count("NSString *languagePair ="), 1)
        self.assertIn("không tự chuyển sang API", self.manager)
        self.assertIn("activateOfflineTranslation", self.manager)

    def test_gemini_translation_uses_latency_sensitive_thinking_level(self):
        self.assertIn('@"thinkingLevel": @"LOW"', self.provider)
        self.assertIn('containsString:@"flash-lite"', self.provider)
        self.assertIn('configuration.timeoutIntervalForRequest = 45.0', self.provider)

    def test_gemini_503_is_retried_and_classified_as_transient_service_unavailable(self):
        self.assertIn("http.statusCode == 503 && retryCount < 2", self.provider)
        self.assertIn("retryCount + 1", self.provider)
        self.assertIn('errorInfo[@"KGTErrorCategory"] = @"service_unavailable"', self.provider)
        runtime = source("src/Runtime/KGTLiveGameRuntime.m")
        self.assertIn('@"service_unavailable": @"Gemini đang quá tải tạm thời"', runtime)

class TranslationFramePlacementTests(unittest.TestCase):
    def test_translation_output_defaults_to_bottom_left_and_reopen_bubble_stays_opposite(self):
        runtime = source("src/Runtime/KGTLiveGameRuntime.m")
        self.assertIn("_translationNormalizedRect = CGRectMake(0.03, 0.68, 0.66, 0.26)", runtime)
        self.assertIn("self.translationNormalizedRect = CGRectMake(0.03, 0.68, 0.66, 0.26)", runtime)
        self.assertIn("bounds.size.width - 70.0", runtime)


class TranslationReliabilityTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.runtime = source("src/Runtime/KGTLiveGameRuntime.m")
        cls.bridge = source("src/Providers/KGTOfflineTranslationBridge.swift")
        cls.provider = source("src/Providers/KGTHTTPTranslationProvider.m")
        cls.service = source("src/Core/KGTTranslationService.m")

    def test_high_confidence_ocr_can_dispatch_one_early_draft_per_stability_window(self):
        self.assertIn("ocr.draft.accepted", self.runtime)
        self.assertIn("averageConfidence >= 0.90", self.runtime)
        self.assertIn("hasDispatchedEarlyDraftForCurrentStabilityWindow", self.runtime)
        self.assertIn("translationMode != KGTTranslationModeAIContext", self.runtime)

    def test_overlay_marks_old_translation_while_new_text_is_pending(self):
        self.assertIn("statusLabel", self.runtime)
        self.assertIn("setTranslationStatus:", self.runtime)
        self.assertIn("Bản dịch cũ · đang cập nhật nội dung mới", self.runtime)
        self.assertIn("Dịch thất bại", self.runtime)

    def test_apple_offline_errors_have_safe_stable_categories(self):
        for category in ("unsupported_pair", "model_not_ready", "session_failed", "timeout"):
            with self.subTest(category=category):
                self.assertIn(category, self.bridge)
        self.assertIn('@"KGTErrorCategory"', self.provider)
        self.assertIn('@"KGTTranslationEngine"', self.provider)

    def test_translation_service_attaches_engine_metadata_without_request_content(self):
        self.assertIn("annotatedTranslationError", self.service)
        self.assertIn("provider.engineIdentifier", self.service)
        self.assertIn("KGTTranslationEngine", self.runtime)
        self.assertIn("KGTErrorCategory", self.runtime)


if __name__ == "__main__":
    unittest.main(verbosity=2)
