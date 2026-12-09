ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
ADDITIONAL_CFLAGS += -DBM_ROOTLESS=1
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = BootManagerPrefs
BootManagerPrefs_FILES = BootManagerPrefsController.m
BootManagerPrefs_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unguarded-availability-new
BootManagerPrefs_FRAMEWORKS = UIKit Foundation ImageIO MobileCoreServices
BootManagerPrefs_WEAK_FRAMEWORKS = PhotosUI
BootManagerPrefs_PRIVATE_FRAMEWORKS = Preferences
BootManagerPrefs_LDFLAGS += -F$(THEOS)/sdks/iPhoneOS16.5.sdk/System/Library/PrivateFrameworks
BootManagerPrefs_INSTALL_PATH = /Library/PreferenceBundles
include $(THEOS_MAKE_PATH)/bundle.mk
