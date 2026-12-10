ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = ParallelAnimationsPrefs
ParallelAnimationsPrefs_FILES = Controller.m
ParallelAnimationsPrefs_RESOURCE_FILES = Info.plist
ParallelAnimationsPrefs_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
ParallelAnimationsPrefs_FRAMEWORKS = UIKit Foundation CoreFoundation
ParallelAnimationsPrefs_PRIVATE_FRAMEWORKS = Preferences
ParallelAnimationsPrefs_LDFLAGS += -F$(THEOS)/sdks/iPhoneOS16.5.sdk/System/Library/PrivateFrameworks
ParallelAnimationsPrefs_INSTALL_PATH = /Library/PreferenceBundles
include $(THEOS_MAKE_PATH)/bundle.mk

