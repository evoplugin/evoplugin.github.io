ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = GesturesPlus
GesturesPlus_FILES = Tweak.xm
GesturesPlus_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics QuartzCore
GesturesPlus_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unguarded-availability-new
SUBPROJECTS = GesturesPlusPrefs
include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
