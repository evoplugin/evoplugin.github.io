ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
ADDITIONAL_CFLAGS += -DBM_ROOTLESS=1
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
TOOL_NAME = bootmanager-helper
bootmanager-helper_FILES = main.m
bootmanager-helper_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
bootmanager-helper_FRAMEWORKS = Foundation ImageIO CoreGraphics
bootmanager-helper_CODESIGN_FLAGS = -Sentitlements.plist
bootmanager-helper_INSTALL_PATH = /usr/libexec
include $(THEOS_MAKE_PATH)/tool.mk
