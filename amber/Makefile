ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:latest:15.0
else
TARGET = iphone:clang:latest:12.0
endif
INSTALL_TARGET_PROCESSES = SpringBoard mediaserverd cameracaptured
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = Amber
Amber_FILES = Tweak.xm
Amber_FRAMEWORKS = Foundation CoreFoundation
Amber_CFLAGS = -Wno-deprecated-declarations
SUBPROJECTS = AmberSpringBoard AmberPrefs
include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
