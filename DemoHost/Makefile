PACKAGE_FORMAT = ipa
TARGET = iphone:clang:16.5:14.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = KGTDemoHost

KGTDemoHost_FILES = \
	main.m \
	KGTDemoHostAppDelegate.m \
	../src/Core/KGTTranslationPipeline.m \
	../src/Core/KGTTranslationService.m \
	../src/Capture/KGTRecognizedText.m \
	../src/Capture/KGTVisionOCRAdapter.m \
	../src/Capture/KGTImageTranslationCoordinator.m \
	../src/APIManager/KGTCredentialVault.m \
	../src/APIManager/KGTProviderAccount.m \
	../src/APIManager/KGTProviderAccountStore.m \
	../src/APIManager/KGTConnectionProfile.m \
	../src/APIManager/KGTConnectionProfileStore.m \
	../src/Providers/KGTHTTPTranslationProvider.m \
	../src/UI/KGTTranslateViewController.m \
	../src/UI/KGTNonJailbreakCaptureViewController.m \
	../src/Presentation/KGTTranslationPiPController.m \
	../src/UI/KGTAPIManagerViewController.m \
	../src/UI/KGTFloatingPanelView.m \
	../src/Presentation/KGTOverlayCoordinator.m

KGTDemoHost_FRAMEWORKS = Foundation UIKit Security Vision PhotosUI SafariServices AVKit AVFoundation ReplayKit CoreMedia CoreVideo CoreImage
KGTDemoHost_CFLAGS = -fobjc-arc -Wall -Wextra
KGTDemoHost_RESOURCE_DIRS = Resources

include $(THEOS_MAKE_PATH)/application.mk
