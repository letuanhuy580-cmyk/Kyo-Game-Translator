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
	src/Core/KGTTranslationPipeline.m \
	src/Core/KGTTranslationService.m \
	src/APIManager/KGTCredentialVault.m \
	src/APIManager/KGTConnectionProfile.m \
	src/APIManager/KGTProviderAccount.m \
	src/APIManager/KGTProviderAccountStore.m \
	src/APIManager/KGTConnectionProfileStore.m \
	src/Providers/KGTHTTPTranslationProvider.m \
	src/UI/KGTFloatingPanelView.m \
	src/UI/KGTAPIManagerViewController.m \
	src/UI/KGTTranslateViewController.m \
	src/UI/KGTSettingsViewController.m \
	src/GameAdapters/BlueArchive/KGTBlueArchiveAdapter.m

KyoGameTranslator_CFLAGS = -fobjc-arc -Wall -Wextra
KyoGameTranslator_FRAMEWORKS = Foundation UIKit Security
KyoGameTranslator_PRIVATE_FRAMEWORKS =
KyoGameTranslator_LIBRARIES =

include $(THEOS_MAKE_PATH)/tweak.mk
