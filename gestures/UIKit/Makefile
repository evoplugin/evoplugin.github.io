ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = GesturesPlusUIKit
GesturesPlusUIKit_FILES = UIKit.xm
GesturesPlusUIKit_CFLAGS = -fobjc-arc
GesturesPlusUIKit_FRAMEWORKS = UIKit Foundation CoreFoundation
include $(THEOS_MAKE_PATH)/tweak.mk
