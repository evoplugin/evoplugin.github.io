ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:latest:15.0
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = AmberPrefs
AmberPrefs_FILES = AmberPrefsController.m
AmberPrefs_FRAMEWORKS = UIKit CoreFoundation
AmberPrefs_PRIVATE_FRAMEWORKS = Preferences
AmberPrefs_LDFLAGS += -F$(THEOS)/sdks/iPhoneOS16.5.sdk/System/Library/PrivateFrameworks
AmberPrefs_INSTALL_PATH = /Library/PreferenceBundles
AmberPrefs_CFLAGS = -fobjc-arc
include $(THEOS_MAKE_PATH)/bundle.mk

