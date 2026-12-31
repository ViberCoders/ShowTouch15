include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = ShowTouch15Prefs
ShowTouch15Prefs_FILES = STRootListController.m
ShowTouch15Prefs_INSTALL_PATH = /Library/PreferenceBundles
ShowTouch15Prefs_FRAMEWORKS = UIKit
ShowTouch15Prefs_PRIVATE_FRAMEWORKS = Preferences
ShowTouch15Prefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk

internal-stage::
	$(ECHO_NOTHING)mkdir -p $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences$(ECHO_END)
	$(ECHO_NOTHING)cp entry.plist $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/ShowTouch15.plist$(ECHO_END)
