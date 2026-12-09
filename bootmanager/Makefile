ARCHS = arm64 arm64e
ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
TARGET = iphone:clang:16.5:15.0
ADDITIONAL_CFLAGS += -DBM_ROOTLESS=1
else
TARGET = iphone:clang:16.5:12.0
endif
include $(THEOS)/makefiles/common.mk
SUBPROJECTS = BootManagerApp Helper
include $(THEOS_MAKE_PATH)/aggregate.mk
