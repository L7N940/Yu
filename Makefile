TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
INSTALL_TARGET_PROCESSES = BuildNowGG

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BNGMenu
BNGMenu_FILES = Tweak.mm Core.mm Menu.mm
BNGMenu_CFLAGS = -fobjc-arc -I. -Wno-unused-variable -Wno-unused-function -Wno-module-import-in-extern-c
BNGMenu_FRAMEWORKS = UIKit Foundation QuartzCore CoreGraphics
BNGMenu_LDFLAGS = -Lvendor/dobby/lib -ldobby

include $(THEOS_MAKE_PATH)/tweak.mk
