ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = GesturesPlusPrefs
GesturesPlusPrefs_FILES = Controller.m
GesturesPlusPrefs_RESOURCE_FILES = Info.plist
GesturesPlusPrefs_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
GesturesPlusPrefs_FRAMEWORKS = UIKit Foundation CoreFoundation
GesturesPlusPrefs_PRIVATE_FRAMEWORKS = Preferences
GesturesPlusPrefs_LDFLAGS += -F$(THEOS)/sdks/iPhoneOS16.5.sdk/System/Library/PrivateFrameworks
GesturesPlusPrefs_INSTALL_PATH = /Library/PreferenceBundles
include $(THEOS_MAKE_PATH)/bundle.mk
