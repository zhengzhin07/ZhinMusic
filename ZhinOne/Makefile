ARCHS = arm64
TARGET = iphone:clang:latest:17.0
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = ZhinMusic
ZhinMusic_FILES = Tweak.x Engine.m Lyrics.m Features.m Preferences.m Menu.m Themes/Glass.m Themes/Design.m
ZhinMusic_CFLAGS = -fobjc-arc -I$(THEOS_PROJECT_DIR) -Wno-deprecated-declarations
ZhinMusic_FRAMEWORKS = UIKit Foundation QuartzCore PhotosUI Photos ImageIO UniformTypeIdentifiers MediaPlayer
include $(THEOS_MAKE_PATH)/tweak.mk
