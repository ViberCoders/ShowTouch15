# arm64 by default. For A12+ (arm64e) build with Xcode: make package ARCHS="arm64 arm64e"
export ARCHS ?= arm64
export TARGET = iphone:clang:15.6:15.0
export THEOS_PACKAGE_SCHEME = rootless
export FINALPACKAGE = 1
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ShowTouch15
ShowTouch15_FILES = Tweak.x
ShowTouch15_CFLAGS = -fobjc-arc
ShowTouch15_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
SUBPROJECTS += prefs record
include $(THEOS_MAKE_PATH)/aggregate.mk
