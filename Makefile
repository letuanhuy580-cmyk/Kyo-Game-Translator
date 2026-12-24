ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = -

ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:latest:15.0
else
TARGET = iphone:clang:latest:14.0
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = KyoGameTranslator

KyoGameTranslator_FILES = \
	Tweak.xm \
	src/Runtime/KGTLiveGameRuntime.m \
	src/Core/KGTTranslationPipeline.m \
	src/Capture/KGTRecognizedText.m \
	src/Capture/KGTChoiceRegionDetector.m \
	src/Capture/KGTVisionOCRAdapter.m \
	src/Capture/KGTImageTranslationCoordinator.m \
	src/Core/KGTTranslationService.m \
	src/APIManager/KGTCredentialVault.m \
	src/APIManager/KGTConnectionProfile.m \
	src/APIManager/KGTProviderAccount.m \
	src/APIManager/KGTProviderAccountStore.m \
	src/APIManager/KGTConnectionProfileStore.m \
	src/Providers/KGTHTTPTranslationProvider.m \
	src/UI/KGTFloatingPanelView.m \
	src/Presentation/KGTOverlayCoordinator.m \
	src/UI/KGTAPIManagerViewController.m \
	src/UI/KGTGameMenuViewController.m \
	src/UI/KGTDisplaySettingsViewController.m \
	src/UI/KGTContextPromptViewController.m \
	src/UI/KGTTranslateViewController.m \
	src/UI/KGTSettingsViewController.m \
	src/GameAdapters/BlueArchive/KGTBlueArchiveAdapter.m

KyoGameTranslator_CFLAGS = -fobjc-arc -Wall -Wextra
KyoGameTranslator_SWIFT_FILES = src/Providers/KGTOfflineTranslationBridge.swift
KyoGameTranslator_FRAMEWORKS = Foundation UIKit QuartzCore Security Vision PhotosUI SafariServices AVFoundation NaturalLanguage SwiftUI
KyoGameTranslator_WEAK_FRAMEWORKS = Translation
KyoGameTranslator_PRIVATE_FRAMEWORKS =
KyoGameTranslator_LIBRARIES =

include $(THEOS_MAKE_PATH)/tweak.mk

BUNDLE_NAME = KyoGameTranslatorPrefs
KyoGameTranslatorPrefs_FILES = \
	src/Preferences/KGTPreferencesRootListController.m \
	src/Capture/KGTRecognizedText.m \
	src/Capture/KGTVisionOCRAdapter.m \
	src/Capture/KGTImageTranslationCoordinator.m \
	src/Core/KGTTranslationPipeline.m \
	src/Core/KGTTranslationService.m \
	src/APIManager/KGTCredentialVault.m \
	src/APIManager/KGTConnectionProfile.m \
	src/APIManager/KGTProviderAccount.m \
	src/APIManager/KGTProviderAccountStore.m \
	src/APIManager/KGTConnectionProfileStore.m \
	src/Providers/KGTHTTPTranslationProvider.m \
	src/UI/KGTFloatingPanelView.m \
	src/Presentation/KGTOverlayCoordinator.m \
	src/UI/KGTAPIManagerViewController.m \
	src/UI/KGTTranslateViewController.m
KyoGameTranslatorPrefs_CFLAGS = -fobjc-arc -Wall -Wextra
KyoGameTranslatorPrefs_SWIFT_FILES = src/Providers/KGTOfflineTranslationBridge.swift
KyoGameTranslatorPrefs_FRAMEWORKS = Foundation UIKit Security Vision PhotosUI SafariServices NaturalLanguage SwiftUI
KyoGameTranslatorPrefs_WEAK_FRAMEWORKS = Translation
KyoGameTranslatorPrefs_PRIVATE_FRAMEWORKS = Preferences
KyoGameTranslatorPrefs_INSTALL_PATH = /Library/PreferenceBundles
KyoGameTranslatorPrefs_RESOURCE_DIRS = Preferences/Resources

include $(THEOS_MAKE_PATH)/bundle.mk
