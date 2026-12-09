ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = IconCustomPrefs
IconCustomPrefs_FILES = Controller.m
IconCustomPrefs_RESOURCE_FILES = Info.plist
IconCustomPrefs_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
IconCustomPrefs_FRAMEWORKS = UIKit Foundation CoreFoundation
IconCustomPrefs_PRIVATE_FRAMEWORKS = Preferences
IconCustomPrefs_LDFLAGS += -F$(THEOS)/sdks/iPhoneOS16.5.sdk/System/Library/PrivateFrameworks
IconCustomPrefs_INSTALL_PATH = /Library/PreferenceBundles
include $(THEOS_MAKE_PATH)/bundle.mk
