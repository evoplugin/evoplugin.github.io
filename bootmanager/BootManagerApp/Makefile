ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
ADDITIONAL_CFLAGS += -DBM_ROOTLESS=1
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
APPLICATION_NAME = BootManager
BootManager_FILES = main.m ../BootManagerPrefs/BootManagerPrefsController.m
BootManager_RESOURCE_FILES = Info.plist
BootManager_CFLAGS = -fobjc-arc -DBM_STANDALONE=1 -Wno-deprecated-declarations -Wno-unguarded-availability-new
BootManager_FRAMEWORKS = UIKit Foundation ImageIO QuartzCore
BootManager_WEAK_FRAMEWORKS = PhotosUI
BootManager_CODESIGN_FLAGS = -Sentitlements.plist
include $(THEOS_MAKE_PATH)/application.mk
