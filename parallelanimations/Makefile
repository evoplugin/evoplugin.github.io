ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = ParallelAnimations
ParallelAnimations_FILES = Tweak.x
ParallelAnimations_FRAMEWORKS = UIKit Foundation CoreFoundation CoreGraphics QuartzCore
ParallelAnimations_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
SUBPROJECTS = ParallelAnimationsPrefs
include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk

