#!/usr/bin/env python3
"""Static contracts for the non-jailbreak ReplayKit -> OCR -> translation -> PiP path."""
from pathlib import Path
import plistlib
import unittest

ROOT = Path(__file__).resolve().parents[1]

def read(path):
    return (ROOT / path).read_text(encoding="utf-8")

class NonJailbreakCaptureTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.handler = read("NonJailbreak/BroadcastExtension/KGTBroadcastSampleHandler.m")
        cls.shared = read("NonJailbreak/Shared/KGTBroadcastShared.h")
        cls.capture_ui = read("src/UI/KGTNonJailbreakCaptureViewController.m")
        cls.pip = read("src/Presentation/KGTTranslationPiPController.m")
        cls.demo_makefile = read("DemoHost/Makefile")
        cls.delegate = read("DemoHost/KGTDemoHostAppDelegate.m")
        cls.build_script = read("scripts/build_non_jb_ipa.sh")
        cls.workflow = read(".github/workflows/non-jb-build.yml")

    def test_replaykit_extension_is_explicit_user_started_broadcast(self):
        info = plistlib.loads(read("NonJailbreak/BroadcastExtension/Info.plist").encode())
        extension = info["NSExtension"]
        self.assertEqual(extension["NSExtensionPointIdentifier"], "com.apple.broadcast-services-upload")
        self.assertEqual(extension["NSExtensionPrincipalClass"], "KGTBroadcastSampleHandler")
        self.assertEqual(extension["NSExtensionAttributes"]["RPBroadcastProcessMode"],
                         "RPBroadcastProcessModeSampleBuffer")
        self.assertIn("RPSystemBroadcastPickerView", self.capture_ui)
        self.assertIn("preferredExtension", self.capture_ui)

    def test_broadcast_frames_are_rate_limited_and_processed_with_vision(self):
        self.assertIn("RPSampleBufferTypeVideo", self.handler)
        self.assertIn("KGTMinimumOCRInterval", self.handler)
        self.assertIn("VNRecognizeTextRequest", self.handler)
        self.assertIn("VNImageRequestHandler", self.handler)
        self.assertIn("request.regionOfInterest = region", self.handler)

    def test_app_group_is_the_only_app_extension_bridge(self):
        self.assertIn("group.com.kyo.gametranslator", self.shared)
        self.assertIn("containerURLForSecurityApplicationGroupIdentifier", self.shared)
        self.assertIn("KGTBroadcastLatestOCRFileName", self.handler)
        self.assertIn("CFNotificationCenterPostNotification", self.handler)
        self.assertIn("CFNotificationCenterAddObserver", self.capture_ui)
        self.assertIn("KGTBroadcastSharedContainerURL", self.capture_ui)

    def test_recognized_text_flows_into_vietnamese_quick_translation(self):
        self.assertIn("KGTTranslationService", self.capture_ui)
        self.assertIn('targetLanguage:@"vi"', self.capture_ui)
        self.assertIn("KGTTranslationModeQuick", self.capture_ui)
        self.assertIn("lastRequestedSourceText", self.capture_ui)

    def test_pip_uses_custom_sample_buffer_content_not_fake_overlay(self):
        self.assertIn("AVSampleBufferDisplayLayer", self.pip)
        self.assertIn("AVPictureInPictureControllerContentSource", self.pip)
        self.assertIn("initWithSampleBufferDisplayLayer", self.pip)
        self.assertIn("CMSampleBufferCreateReadyWithImageBuffer", self.pip)
        self.assertIn("startPictureInPicture", self.pip)
        self.assertIn("boundingRectWithSize", self.pip)

    def test_app_main_target_links_non_jailbreak_modules(self):
        self.assertIn("KGTNonJailbreakCaptureViewController.m", self.demo_makefile)
        self.assertIn("KGTTranslationPiPController.m", self.demo_makefile)
        for framework in ("AVKit", "AVFoundation", "ReplayKit", "CoreMedia", "CoreVideo"):
            self.assertIn(framework, self.demo_makefile)
        self.assertIn("KGTNonJailbreakCaptureViewController *home", self.delegate)

    def test_packager_embeds_and_checks_upload_extension(self):
        self.assertIn("KyoBroadcastExtension.appex", self.build_script)
        self.assertIn("KyoBroadcastExtension", self.build_script)
        self.assertIn("codesign --verify --deep --strict", self.build_script)
        self.assertIn("PlugIns/KyoBroadcastExtension.appex", self.build_script)
        self.assertIn("Kyo-Game-Translator-NonJB.ipa", self.build_script)

    def test_no_private_process_access_or_unrequested_capture(self):
        for forbidden in ("task_for_pid", "mach_vm_read", "mach_vm_write",
                          "CGWindowListCreateImage", "MSHookFunction", "dlopen("):
            with self.subTest(forbidden=forbidden):
                self.assertNotIn(forbidden, self.handler)
                self.assertNotIn(forbidden, self.capture_ui)

if __name__ == "__main__":
    unittest.main(verbosity=2)
