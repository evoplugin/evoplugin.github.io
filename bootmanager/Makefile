ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
ADDITIONAL_CFLAGS += -DBM_ROOTLESS=1
else
TARGET = iphone:clang:16.5:12.0
endif
INSTALL_TARGET_PROCESSES = SpringBoard Preferences
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = BootManager
BootManager_FILES = Tweak.xm
BootManager_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
BootManager_FRAMEWORKS = UIKit Foundation ImageIO
SUBPROJECTS = BootManagerPrefs Helper
include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
