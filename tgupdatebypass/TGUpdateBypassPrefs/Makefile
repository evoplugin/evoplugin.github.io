ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
else
TARGET = iphone:clang:16.5:9.0
endif
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = TGUpdateBypassPrefs
TGUpdateBypassPrefs_FILES = Controller.m
TGUpdateBypassPrefs_INSTALL_PATH = /Library/PreferenceBundles
TGUpdateBypassPrefs_FRAMEWORKS = UIKit Foundation CoreFoundation
TGUpdateBypassPrefs_PRIVATE_FRAMEWORKS = Preferences
TGUpdateBypassPrefs_RESOURCE_FILES = Info.plist
TGUpdateBypassPrefs_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unguarded-availability-new
include $(THEOS_MAKE_PATH)/bundle.mk
