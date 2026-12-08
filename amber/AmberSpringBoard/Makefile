ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:latest:15.0
else
TARGET = iphone:clang:latest:12.0
endif
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = AmberSpringBoard
AmberSpringBoard_FILES = AmberSpringBoard.xm
AmberSpringBoard_CFLAGS = -fobjc-arc
AmberSpringBoard_FRAMEWORKS = UIKit Foundation CoreFoundation
include $(THEOS_MAKE_PATH)/tweak.mk
