ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
else
TARGET = iphone:clang:16.5:9.0
endif
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = TGUpdateBypass
TGUpdateBypass_FILES = Tweak.xm
TGUpdateBypass_FRAMEWORKS = Foundation CoreFoundation CoreGraphics
TGUpdateBypass_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unguarded-availability-new
SUBPROJECTS = TGUpdateBypassPrefs
include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
